import assert from "node:assert/strict";
import test from "node:test";
import { admitRelease, renderFormula } from "../tools/cumulus-formula.mjs";

const targets = ["aarch64-apple-darwin", "x86_64-unknown-linux-musl", "aarch64-unknown-linux-musl"];

function example(tag = "v0.2.0") {
  const release = { tagName: tag, isDraft: false, isPrerelease: false, isImmutable: true };
  const statement = {
    predicate: { repository: "vaportown/cumulus", tag },
    subject: [
      { uri: `pkg:github/vaportown/cumulus@${tag}`, digest: { sha1: "c".repeat(40) } },
      ...targets.map((target, i) => ({
        name: `cumulus-${target}`, digest: { sha256: String(i + 1).repeat(64) },
      })),
    ],
  };
  return [tag, release, statement];
}

test("Cumulus installs the signed macOS and static Linux assets", () => {
  const record = admitRelease(null, ...example());
  const ruby = renderFormula(record);
  assert.equal(record.tagObject, "c".repeat(40));
  assert.match(ruby, /class Cumulus < Formula/);
  for (const [i, target] of targets.entries()) {
    const url = `https://github.com/vaportown/cumulus/releases/download/v0.2.0/cumulus-${target}`;
    assert(ruby.includes(`url "${url}"`));
    assert(ruby.includes(`sha256 "${String(i + 1).repeat(64)}"`));
  }
  assert.match(ruby, /cumulus demo/);
  assert.match(ruby, /cumulus test --json/);
  record.targets[targets[0]].url = "https://example.com/cumulus";
  assert.throws(() => renderFormula(record));
});

test("The formula probes the installed CLI with source and guide edits in memory", () => {
  const ruby = renderFormula(admitRelease(null, ...example("v0.10.0")));
  assert(ruby.includes('edit = { before: "Linux", after: "macOS" }.to_json'));
  assert(ruby.includes('"targets" => "source", "guide.md" => "document"'));
  assert(ruby.includes('pipe_output("#{bin}/cumulus probe #{path} --stdin --json", edit, 0)'));
  assert(ruby.includes('assert_equal ["platform"], probe.fetch("affected")'));
  assert(ruby.includes('assert_equal ["platform"], probe.fetch(kind)'));
  assert(ruby.includes('assert_equal "Linux", targets.read'));
  assert(ruby.includes('assert_equal guide_text, guide.read'));
});

test("The installed CLI distinguishes a supported build from its preview flag", () => {
  const ruby = renderFormula(admitRelease(null, ...example("v0.11.0")));
  assert(ruby.includes('{"path":"builds.json","pointer":"","each":"/supported","equals":[true]}'));
  assert(ruby.includes('probe builds.json --value false --json'));
  assert(ruby.includes('shell_output("#{field} --pointer /0/supported")'));
  assert(ruby.includes('assert_equal ["platform"], changed.fetch("broken")'));
  assert(ruby.includes('shell_output("#{field} --pointer /0/preview", 1)'));
  assert(ruby.includes('assert_empty control.fetch("affected")'));
  assert(ruby.includes('assert_equal builds_text, builds.read'));
});

test("A stale platform review withholds the separate build passage until the source is restored", () => {
  const ruby = renderFormula(admitRelease(null, ...example("v0.12.0")));
  assert.equal(ruby.match(/targets\.write\(/g)?.length, 1, "Homebrew Pathname#write refuses to overwrite a file");
  const steps = [
    '"path":"builds.json","pointer":"/0/os","equals":"Linux"',
    'File.write(targets, "macOS")',
    '(testpath/"cumulus.reviews.json").write(reviews)',
    'assert_equal "ok", current.fetch("status")',
    'chunks = "#{bin}/cumulus chunks build --require-reviews --jsonl"',
    'assert_empty shell_output("#{chunks} 2>withheld.txt", 1)',
    'assert_match "passages withheld", (testpath/"withheld.txt").read',
    'File.write(targets, "Linux")',
    'passage = JSON.parse(shell_output(chunks))',
    'assert_equal current, passage',
    'assert_equal "build", passage.fetch("claim")',
    'assert_equal "The build names an OS.", passage.fetch("text")',
    'assert_equal "supported", passage.fetch("assessment")',
  ];
  let offset = 0;
  for (const step of steps) {
    const found = ruby.indexOf(step, offset);
    assert.notEqual(found, -1, step);
    offset = found + step.length;
  }
});

test("Cumulus refuses a mutable release, wrong identity, or missing or ambiguous signed asset", () => {
  for (const change of [
    ([, r]) => { r.isDraft = true; },
    ([, r]) => { r.isPrerelease = true; },
    ([, r]) => { r.isImmutable = false; },
    ([, r]) => { r.tagName = "v1.0.0"; },
    ([, , s]) => { s.predicate.repository = "other/cumulus"; },
    ([, , s]) => { s.predicate.tag = "v1.0.0"; },
    ([, , s]) => { s.subject[0].uri = "pkg:github/other/cumulus@v0.2.0"; },
    ([, , s]) => { s.subject[1].digest.sha256 = "bad"; },
    ([, , s]) => { s.subject.push(s.subject[2]); },
    ([, , s]) => { s.subject.pop(); },
  ]) {
    const input = example();
    change(input);
    assert.throws(() => admitRelease(null, ...input));
  }
  assert.throws(() => admitRelease(null, ...example("v0.2.0-rc.1")));
});

test("Cumulus accepts a repeat or forward update and rejects rollbacks and digest drift", () => {
  const record = admitRelease(null, ...example());
  assert.deepEqual(admitRelease(record, ...example()), record);
  assert.equal(admitRelease(record, ...example("v0.10.0")).version, "0.10.0");
  assert.throws(() => admitRelease(record, ...example("v0.1.9")), /rollback/);
  const mutated = example();
  mutated[2].subject[2].digest.sha256 = "e".repeat(64);
  assert.throws(() => admitRelease(record, ...mutated), /cannot change/);
});
