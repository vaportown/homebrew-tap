"""Return a temporarily enabled distribution workflow to manual pause.

Only handles an existing manual run in this tap. Never dispatches, reruns or
cancels a workflow. The caller must have permission to pause this workflow.
"""
import argparse
import json
import os
import signal
import subprocess
import time


REPO = 'vaportown/homebrew-tap'
# GitHub's API takes a workflow's file name in place of its number.
WORKFLOWS = {'mirror': 'mirror-vaporcut.yml', 'update': 'update-vaporcut.yml'}


def api(route, *, disable=False):
    result = subprocess.run(
        ['gh', 'api', '--method', 'PUT' if disable else 'GET',
         f'repos/{REPO}/actions/{route}'], check=True, stdout=subprocess.PIPE, timeout=25)
    return json.loads(result.stdout) if result.stdout else None


def pause(workflow, run_id):
    """Handle a lost response or an eventually consistent disable readback."""
    for delay in (0, 2, 8, 15):
        if delay:
            time.sleep(delay)
        try:
            state = api(workflow)['state']
            if state == 'disabled_manually':
                return
            if state != 'active':
                raise RuntimeError(f'Unexpected state {state} for {workflow}')
            # Every attempt, including a retry after an ambiguous PUT, must
            # still belong to the manual run the operator selected.
            check_latest(workflow, run_id)
            api(workflow + '/disable', disable=True)
        except subprocess.SubprocessError:
            # A 403 may mean the previous disable took effect. Only a fresh
            # read can confirm that, including on the last attempt.
            pass
        try:
            if api(workflow)['state'] == 'disabled_manually':
                return
        except subprocess.SubprocessError:
            pass
    raise RuntimeError(f'Could not verify the latest attempt and pause for {workflow}. Check GitHub now.')


def run_info(kind, run_id):
    run = api(f'runs/{run_id}')
    if not (run['id'] == run_id and run['repository']['full_name'] == REPO
            and run['path'] == f'.github/workflows/{WORKFLOWS[kind]}' and run['run_attempt'] == 1
            and run['event'] == 'workflow_dispatch' and run['head_branch'] == 'main'):
        raise ValueError('Expected the original manual run of this workflow on main')
    return run


def check_latest(workflow, run_id):
    latest = api(workflow + '/runs?per_page=1')['workflow_runs']
    if not latest or latest[0]['id'] != run_id or latest[0].get('run_attempt') != 1:
        raise ValueError('A different run or attempt is current. Inspect the workflow before pausing.')


def finish(kind, run_id):
    workflow = f'workflows/{WORKFLOWS[kind]}'
    for delay in (0, 2, 8):
        if delay:
            time.sleep(delay)
        try:
            run = run_info(kind, run_id)
            check_latest(workflow, run_id)
            break
        except subprocess.SubprocessError:
            pass
    else:
        raise RuntimeError('Cannot verify the original run. Check the workflow in GitHub now.')
    try:
        # Disabling at dispatch acknowledgement can strand the run with no
        # jobs. Allow job creation while keeping the enable window bounded.
        if run['status'] != 'completed' and api(workflow)['state'] == 'active':
            try:
                subprocess.run(['gh', 'run', 'watch', str(run_id), '--repo', REPO,
                                '--interval', '75', '--compact'], timeout=480, check=True)
            except subprocess.TimeoutExpired:
                pass
    finally:
        pause(workflow, run_id)
    result = run_info(kind, run_id)
    jobs = api(f'runs/{run_id}/attempts/1/jobs')
    if not jobs['total_count']:
        raise RuntimeError(f'Paused. Run {run_id} has no jobs. Check its status and archive records before any further action.')
    if result['conclusion'] != 'success' or result['status'] != 'completed':
        raise RuntimeError(f"Paused. Follow existing run {run_id} ({result['conclusion'] or result['status']}).")
    print(f'Confirmed {kind} run {run_id} succeeded and its workflow is paused.')


def interrupted(*_):
    raise KeyboardInterrupt


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('workflow', choices=WORKFLOWS)
    parser.add_argument('run', type=int)
    args = parser.parse_args()
    if args.run <= 0:
        parser.error('The GitHub run ID must be positive.')
    os.environ.setdefault('NotificationTimeoutSeconds', '1250')
    for sig in (signal.SIGTERM, signal.SIGHUP):
        signal.signal(sig, interrupted)
    finish(args.workflow, args.run)
