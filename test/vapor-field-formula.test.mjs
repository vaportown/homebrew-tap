import assert from "node:assert/strict";
import test from "node:test";
import { admitRelease, renderFormula } from "../tools/vapor-field-formula.mjs";

const targets = ["aarch64-apple-darwin", "x86_64-unknown-linux-musl", "aarch64-unknown-linux-musl"];

function fixture(tag = "v1.2.3") {
  const release = { tagName: tag, isDraft: false, isPrerelease: false, isImmutable: true };
  const statement = {
    predicate: { repository: "vaportown/vapor", tag },
    subject: [
      { uri: `pkg:github/vaportown/vapor@${tag}`, digest: { sha1: "a".repeat(40) } },
      { name: `vapor-${tag}-aarch64-apple-darwin.tar.gz`, digest: { sha256: "b".repeat(64) } },
      { name: `vapor-field-${tag}-x86_64-unknown-linux-gnu.tar.gz`, digest: { sha256: "c".repeat(64) } },
      ...targets.map((target, i) => ({
        name: `vapor-field-${tag}-${target}.tar.gz`, digest: { sha256: String(i + 1).repeat(64) },
      })),
    ],
  };
  return [tag, release, statement];
}

test("Field installs one command from the signed standalone Mac and static Linux archives", () => {
  const record = admitRelease(null, ...fixture());
  const ruby = renderFormula(record);
  assert.equal(record.tagObject, "a".repeat(40));
  assert.match(ruby, /class VaporField < Formula/);
  assert.match(ruby, /bin.install "vapor-field"/);
  assert.doesNotMatch(ruby, /linux-gnu|vapor-v1/);
  for (const [i, target] of targets.entries()) {
    assert(ruby.includes(`url "https://github.com/vaportown/vapor/releases/download/v1.2.3/vapor-field-v1.2.3-${target}.tar.gz"`));
    assert(ruby.includes(`sha256 "${String(i + 1).repeat(64)}"`));
  }
  record.targets[targets[0]].url = "https://example.com/vapor-field";
  assert.throws(() => renderFormula(record));
});

test("Field refuses unpublished releases, missing or duplicate assets, and a different signer repository", () => {
  for (const mutate of [
    (r) => { r.isPrerelease = true; },
    (r) => { r.isDraft = true; },
    (r) => { r.isImmutable = false; },
    (r) => { r.tagName = "v2.0.0"; },
    (_, s) => { s.predicate.repository = "example/vapor"; },
    (_, s) => { s.predicate.tag = "v0.1.0"; },
    (_, s) => s.subject.shift(),
    (_, s) => s.subject.splice(3, 1),
    (_, s) => s.subject.push(s.subject.at(-1)),
    (_, s) => { s.subject.at(-1).digest.sha256 = ""; },
  ]) {
    const [tag, release, statement] = fixture();
    mutate(release, statement);
    assert.throws(() => admitRelease(null, tag, release, statement));
  }
});

test("Field permits a newer release but refuses rollback or drift", () => {
  const installed = admitRelease(null, ...fixture());
  assert.deepEqual(admitRelease(installed, ...fixture()), installed);
  assert.equal(admitRelease(installed, ...fixture("v1.10.0")).version, "1.10.0");
  assert.throws(() => admitRelease(installed, ...fixture("v1.2.2")), /rollback/);
  const [tag, release, statement] = fixture();
  statement.subject.at(-1).digest.sha256 = "d".repeat(64);
  assert.throws(() => admitRelease(installed, tag, release, statement), /cannot change/);
});
