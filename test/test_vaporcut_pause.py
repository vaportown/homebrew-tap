import importlib.util
from pathlib import Path
import subprocess
import unittest
from unittest import mock


source = Path(__file__).resolve().parents[1] / 'tools/vaporcut-pause-after-run.py'
spec = importlib.util.spec_from_file_location('pause', source)
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)


class PauseTests(unittest.TestCase):
    def setUp(self):
        self.run_info = dict(id=41, repository={'full_name': m.REPO},
                             event='workflow_dispatch', run_attempt=1, head_branch='main',
                             path='.github/workflows/mirror-vaporcut.yml', status='queued', conclusion=None)
        self.history = []
        self.jobs = 0
        self.active = True
        self.latest = 41
        self.workflow = 'workflows/mirror-vaporcut.yml'
        for patch in (mock.patch.object(m, 'api', side_effect=self.api),
                      mock.patch.object(m.time, 'sleep'),
                      mock.patch.object(m.subprocess, 'run', side_effect=self.watch)):
            patch.start()
            self.addCleanup(patch.stop)

    def api(self, route, *, disable=False):
        if disable:
            self.assertEqual(route, self.workflow + '/disable')
            self.active = False
            self.history.append('pause')
            return
        if route == 'runs/41':
            return self.run_info.copy()
        if route == self.workflow + '/runs?per_page=1':
            return {'workflow_runs': [{'id': self.latest, 'run_attempt': self.run_info['run_attempt']}]}
        if route == self.workflow:
            return {'state': 'active' if self.active else 'disabled_manually'}
        if route == 'runs/41/attempts/1/jobs':
            return {'total_count': self.jobs}
        self.fail(route)

    def watch(self, cmd, *, timeout, check):
        self.assertEqual(cmd[:6], ['gh', 'run', 'watch', '41', '--repo', m.REPO])
        self.assertLessEqual(timeout, 480)
        self.assertTrue(check)
        self.assertTrue(self.active)
        self.history.append('watch')
        self.run_info.update(status='completed', conclusion='success')
        self.jobs = 1

    def test_waits_for_the_existing_run_before_pausing(self):
        m.finish('mirror', 41)
        self.assertEqual(self.history, ['watch', 'pause'])

    def test_ambiguous_or_interrupted_watches_always_attempt_to_pause(self):
        for error, expected in [(subprocess.TimeoutExpired('gh', 480), RuntimeError),
                                (KeyboardInterrupt(), KeyboardInterrupt),
                                (subprocess.CalledProcessError(1, 'gh'), subprocess.CalledProcessError)]:
            self.active = True
            self.history.clear()
            m.subprocess.run.side_effect = error
            with self.subTest(error=error), self.assertRaises(expected):
                m.finish('mirror', 41)
            self.assertEqual(self.history, ['pause'])

    def test_wrong_run_or_later_dispatch_never_pauses(self):
        for key, value in [('repository', {'full_name': 'other/tap'}), ('run_attempt', 2),
                           ('head_branch', 'other'), ('event', 'schedule'),
                           ('path', '.github/workflows/update-vaporcut.yml')]:
            with self.subTest(key=key), mock.patch.dict(self.run_info, {key: value}), self.assertRaises(ValueError):
                m.finish('mirror', 41)
        self.latest = 99
        with self.assertRaises(ValueError):
            m.finish('mirror', 41)
        self.assertEqual(self.history, [])

    def test_another_run_appears_during_the_watch(self):
        def another(*args, **kwargs):
            self.latest = 99
        m.subprocess.run.side_effect = another
        with self.assertRaisesRegex(ValueError, 'different run'):
            m.finish('mirror', 41)
        self.assertTrue(self.active)

    def test_disable_readback_recovers_a_lost_response(self):
        latest = self.api(self.workflow + '/runs?per_page=1')
        with mock.patch.object(m, 'api', side_effect=[{'state': 'active'},
                               latest, subprocess.CalledProcessError(1, 'gh'), {'state': 'disabled_manually'}]) as request:
            m.pause(self.workflow, 41)
            self.assertEqual(request.call_count, 4)
        with mock.patch.object(m, 'api', side_effect=[{'state': 'active'}, latest, None, {'state': 'active'}] * 4):
            with self.assertRaisesRegex(RuntimeError, 'verify'):
                m.pause(self.workflow, 41)

    def test_same_id_new_attempt_during_watch_is_not_paused(self):
        def rerun(*args, **kwargs):
            self.run_info['run_attempt'] = 2
        m.subprocess.run.side_effect = rerun
        with self.assertRaisesRegex(ValueError, 'different run or attempt'):
            m.finish('mirror', 41)
        self.assertTrue(self.active)

    def test_pause_recovers_a_transient_ownership_read_timeout(self):
        reads = []
        def delayed(route, **kwargs):
            if route.endswith('runs?per_page=1'):
                reads.append(route)
                if len(reads) == 2:
                    raise subprocess.TimeoutExpired('gh', 25)
            return self.api(route, **kwargs)
        m.api.side_effect = delayed
        m.finish('mirror', 41)
        self.assertEqual(len(reads), 3)
        self.assertEqual(self.history, ['watch', 'pause'])

    def test_lost_disable_then_rerun_refuses_second_disable(self):
        def changed(route, **kwargs):
            if kwargs.get('disable'):
                self.history.append('attempt')
                self.run_info['run_attempt'] = 2
                raise subprocess.TimeoutExpired('gh', 25)
            return self.api(route, **kwargs)
        m.api.side_effect = changed
        with self.assertRaisesRegex(ValueError, 'different run or attempt'):
            m.finish('mirror', 41)
        self.assertEqual(self.history, ['watch', 'attempt'])

    def test_zero_jobs_or_unsuccessful_conclusion_is_not_a_delivery(self):
        self.active = False
        self.run_info.update(status='completed', conclusion='success')
        with self.assertRaisesRegex(RuntimeError, 'no jobs'):
            m.finish('mirror', 41)
        self.jobs = 1
        self.run_info.update(conclusion='failure')
        with self.assertRaisesRegex(RuntimeError, 'failure'):
            m.finish('mirror', 41)
        self.assertEqual(self.history, [])
