#!/usr/bin/env node
// Refresh with a named tag. Only the GitHub-signed release statement can supply new digests.
import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import { readFile, writeFile } from "node:fs/promises";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const repo = "vaportown/vapor";
const catalog = "catalog/vapor-field.json";
const formula = "Formula/vapor-field.rb";
const platforms = ["aarch64-apple-darwin", "x86_64-unknown-linux-musl", "aarch64-unknown-linux-musl"];
const versionPattern = /^(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})$/;
const archive = (version, target) => `vapor-field-v${version}-${target}.tar.gz`;
const url = (version, target) => `https://github.com/${repo}/releases/download/v${version}/${archive(version, target)}`;

function validate(record) {
  assert.equal(record.schemaVersion, 1);
  assert.equal(record.product, "vapor-field");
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
  assert.equal(refs.length, 1, "Expected one signed Vapor tag");
  const targets = {};
  for (const target of platforms) {
    const name = archive(version, target);
    const files = statement.subject.filter((s) => s.name === name);
    assert.equal(files.length, 1, `Expected one signed ${name}`);
    targets[target] = { sha256: files[0].digest.sha256, url: url(version, target) };
  }
  const next = validate({
    schemaVersion: 1, product: "vapor-field", version, tagObject: refs[0].digest.sha1, targets,
  });
  if (previous) {
    const before = validate(previous).version.split(".").map(Number);
    const after = version.split(".").map(Number);
    const difference = before.findIndex((part, i) => part !== after[i]);
    if (difference === -1) assert.deepEqual(previous, next, "A published version cannot change");
    else assert(after[difference] > before[difference], "Refusing a Vapor Field rollback");
  }
  return next;
}

export function renderFormula(record) {
  const { targets } = validate(record);
  const [mac, x64, arm] = platforms.map((target) => targets[target]);
  return `# frozen_string_literal: true

# Generated from catalog/vapor-field.json by tools/vapor-field-formula.mjs.
class VaporField < Formula
  desc "Share project decisions and reserve files with coding agents"
  homepage "https://vapor.town/field"
  url "${mac.url}"
  sha256 "${mac.sha256}"
  license "FSL-1.1-MIT"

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
    bin.install "vapor-field"
  end

  test do
    assert_equal "vapor-field #{version}", shell_output("#{bin}/vapor-field --version").strip
    system bin/"vapor-field", "--as", "ada", "work", "upload.test", "Test retries.", "--file", "src/upload.rs"
    rows = JSON.parse(shell_output("#{bin}/vapor-field find --file src/upload.rs --json")).fetch("entries")
    assert_equal ["local:ada"], rows.map { |row| row.fetch("session") }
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
