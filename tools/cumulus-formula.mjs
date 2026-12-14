#!/usr/bin/env node
// Refresh with a named tag. Only the GitHub-signed release statement can supply new digests.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFile, writeFile } from "node:fs/promises";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const repo = "vaportown/cumulus";
const catalog = "catalog/cumulus.json";
const formula = "Formula/cumulus.rb";
const platforms = ["aarch64-apple-darwin", "x86_64-unknown-linux-musl", "aarch64-unknown-linux-musl"];
const versionPattern = /^(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})$/;
const url = (version, target) => `https://github.com/${repo}/releases/download/v${version}/cumulus-${target}`;

function validate(record) {
  assert.equal(record.schemaVersion, 1);
  assert.equal(record.product, "cumulus");
  assert.match(record.version, versionPattern);
  assert.match(record.tagObject, /^[a-f0-9]{40}$/);
  assert.deepEqual(Object.keys(record.targets).sort(), [...platforms].sort());
  for (const target of platforms) {
    assert.equal(record.targets[target].url, url(record.version, target));
    assert.match(record.targets[target].sha256, /^[a-f0-9]{64}$/);
  }
  return record;
}

export function admitRelease(previous, tag, release, statement) {
  const version = tag.slice(1);
  assert.match(version, versionPattern);
  assert.equal(tag, `v${version}`);
  assert.equal(release.tagName, tag);
  assert.equal(release.isDraft, false);
  assert.equal(release.isPrerelease, false);
  assert.equal(release.isImmutable, true);
  assert.equal(statement.predicate.repository, repo);
  assert.equal(statement.predicate.tag, tag);
  const refs = statement.subject.filter((s) => s.uri === `pkg:github/${repo}@${tag}`);
  assert.equal(refs.length, 1, "Expected one signed Cumulus tag");
  const targets = {};
  for (const target of platforms) {
    const name = `cumulus-${target}`;
    const files = statement.subject.filter((s) => s.name === name);
    assert.equal(files.length, 1, `Expected one signed ${name}`);
    targets[target] = { sha256: files[0].digest.sha256, url: url(version, target) };
  }
  const next = validate({
    schemaVersion: 1, product: "cumulus", version, tagObject: refs[0].digest.sha1, targets,
  });
  if (previous) {
    const before = validate(previous).version.split(".").map(Number);
    const after = version.split(".").map(Number);
    const difference = before.findIndex((part, i) => part !== after[i]);
    if (difference === -1) assert.deepEqual(previous, next, "A published version cannot change");
    else assert(after[difference] > before[difference], "Refusing a Cumulus rollback");
  }
  return next;
}

export function renderFormula(record) {
  const { targets } = validate(record);
  const [mac, x64, arm] = platforms.map((target) => targets[target]);
  return `# frozen_string_literal: true

# Generated from catalog/cumulus.json by tools/cumulus-formula.mjs.
class Cumulus < Formula
  desc "Find documentation to review when its sources change"
  homepage "https://vapor.town/cumulus"
  url "${mac.url}"
  sha256 "${mac.sha256}"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "${x64.url}"
      sha256 "${x64.sha256}"
    end
    on_arm do
      url "${arm.url}"
      sha256 "${arm.sha256}"
    end
  end

  def install
    binaries = Dir["cumulus-*"].select { |file| File.file?(file) }
    odie "Expected one Cumulus binary" unless binaries.one?
    bin.install binaries.first => "cumulus"
  end

  test do
    assert_equal version.to_s, shell_output("#{bin}/cumulus --version").strip
    assert_match "cli.platforms", shell_output("#{bin}/cumulus demo")

    (testpath/"cumulus.json").write <<~JSON
      {"version":1,"documents":["guide.md"],"claims":{"platform":{
        "statement":"Supports Linux","review":"Read targets","sources":[
          {"path":"targets"},
          {"path":"builds.json","pointer":"","each":"/supported","equals":[true]}
        ]
      },"build":{
        "statement":"The build names an OS","review":"Read the build list",
        "sources":[{"path":"builds.json","pointer":"/0/os","equals":"Linux"}]
      }}}
    JSON
    guide = testpath/"guide.md"
    guide_text = <<~MARKDOWN
      <!-- claim[platform] -->
      Supports Linux.

      <!-- claim[build] -->
      The build names an OS.
    MARKDOWN
    guide.write(guide_text)
    targets = testpath/"targets"
    targets.write("Linux")
    builds = testpath/"builds.json"
    builds_text = [{ os: "Linux", supported: true, preview: true }].to_json
    builds.write(builds_text)
    (testpath/"cumulus.tests.json").write <<~JSON
      {"version":1,"cases":{"replace-linux":{
        "path":"targets","before":"Linux","after":"macOS","expect":["platform"]
      }}}
    JSON
    result = JSON.parse(shell_output("#{bin}/cumulus test --json")).fetch(0)
    assert_equal ["platform"], result.fetch("affected")

    edit = { before: "Linux", after: "macOS" }.to_json
    { "targets" => "source", "guide.md" => "document" }.each do |path, kind|
      probe = JSON.parse(pipe_output("#{bin}/cumulus probe #{path} --stdin --json", edit, 0))
      assert_equal ["platform"], probe.fetch("affected")
      assert_equal ["platform"], probe.fetch(kind)
    end

    field = "#{bin}/cumulus probe builds.json --value false --json"
    changed = JSON.parse(shell_output("#{field} --pointer /0/supported"))
    assert_equal ["platform"], changed.fetch("broken")
    control = JSON.parse(shell_output("#{field} --pointer /0/preview", 1))
    assert_empty control.fetch("affected")
    assert_equal builds_text, builds.read
    assert_equal "Linux", targets.read
    assert_equal guide_text, guide.read

    batch = JSON.parse(shell_output("#{bin}/cumulus prepare"))
    batch.fetch("decisions").fetch("platform").merge!("assessment" => "supported", "evidence" => "Linux in targets")
    batch.fetch("decisions").fetch("build").merge!("assessment" => "supported", "evidence" => "OS in builds.json")
    command = "#{bin}/cumulus record-batch"
    reviews = pipe_output(command, batch.to_json, 0)
    assert_equal "supported", JSON.parse(reviews).dig("platform", "assessment")

    File.write(targets, "macOS")
    assert_empty pipe_output("#{command} 2>error.txt", batch.to_json, 2)
    assert_match "inputs changed", (testpath/"error.txt").read

    # An unrelated stale review must withhold even the requested passage.
    (testpath/"cumulus.reviews.json").write(reviews)
    current = JSON.parse(shell_output("#{bin}/cumulus chunks build --jsonl"))
    assert_equal "ok", current.fetch("status")
    chunks = "#{bin}/cumulus chunks build --require-reviews --jsonl"
    assert_empty shell_output("#{chunks} 2>withheld.txt", 1)
    assert_match "passages withheld", (testpath/"withheld.txt").read
    File.write(targets, "Linux")
    passage = JSON.parse(shell_output(chunks))
    assert_equal current, passage
    assert_equal "build", passage.fetch("claim")
    assert_equal "The build names an OS.", passage.fetch("text")
    assert_equal "supported", passage.fetch("assessment")
  end
end
`;
}

function github(...args) {
  const output = execFileSync("gh", ["release", ...args, "--repo", repo], {
    encoding: "utf8",
    timeout: 60000,
  });
  return JSON.parse(output);
}

async function main([mode = "--check", tag, ...extra]) {
  assert(
    !extra.length && ((mode === "--refresh" && tag?.startsWith("v") && versionPattern.test(tag.slice(1))) ||
      (["--check", "--verify"].includes(mode) && tag === undefined)),
    "Use --check, --verify, or --refresh vX.Y.Z",
  );
  const current = await readFile(catalog, "utf8").then(JSON.parse).catch((error) => {
    if (mode === "--refresh" && error.code === "ENOENT") return null;
    throw error;
  });
  if (current) validate(current);
  if (mode !== "--check") {
    const ref = tag ?? `v${current.version}`;
    const metadata = github("view", ref, "--json", "tagName,isDraft,isPrerelease,isImmutable");
    const signed = github("verify", ref, "--format", "json");
    const next = admitRelease(current, ref, metadata, signed.verificationResult.statement);
    if (mode === "--refresh") {
      await writeFile(catalog, `${JSON.stringify(next, null, 2)}\n`);
      await writeFile(formula, renderFormula(next));
      return;
    }
    assert.deepEqual(current, next);
  }
  assert.equal(await readFile(formula, "utf8"), renderFormula(current));
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  await main(process.argv.slice(2));
}
