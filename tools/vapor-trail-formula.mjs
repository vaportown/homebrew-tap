#!/usr/bin/env node
// Keep Formula/vapor-trail.rb synchronized with catalog/vapor-trail.json and vaportown/vapor-trail releases.
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { dirname, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const REPO = "vaportown/vapor-trail";
const TARGETS = [
  "aarch64-apple-darwin",
  "x86_64-unknown-linux-gnu",
  "aarch64-unknown-linux-musl",
];
const VERSION_RE = /^(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})\.(0|[1-9]\d{0,8})$/;
const SHA_RE = /^[a-f0-9]{64}$/;

const need = (ok, msg) => {
  if (!ok) throw new Error(msg);
};
const json = (v) => `${JSON.stringify(v, null, 2)}\n`;

export function trailAssetUrl(version, target) {
  return `https://github.com/${REPO}/releases/download/v${version}/trail-${target}`;
}

export function validateTrailRelease(manifest) {
  need(
    manifest?.schemaVersion === 1 &&
      manifest.product === "vapor-trail" &&
      typeof manifest.version === "string" &&
      VERSION_RE.test(manifest.version),
    "Invalid vapor-trail release version",
  );
  need(manifest.targets && typeof manifest.targets === "object", "Missing vapor-trail targets");
  const out = { schemaVersion: 1, product: "vapor-trail", version: manifest.version, targets: {} };
  for (const target of TARGETS) {
    const entry = manifest.targets[target];
    need(entry && SHA_RE.test(entry.sha256 ?? ""), `Missing valid sha256 for ${target}`);
    const expectedUrl = trailAssetUrl(manifest.version, target);
    need(entry.url === expectedUrl, `Unexpected asset URL for ${target}: ${entry.url}`);
    out.targets[target] = { sha256: entry.sha256, url: expectedUrl };
  }
  return out;
}

export function admitTrailUpdate(previous, next) {
  const admitted = validateTrailRelease(next);
  if (!previous) return admitted;
  const current = validateTrailRelease(previous);
  const a = current.version.split(".").map(Number);
  const b = admitted.version.split(".").map(Number);
  const first = a.findIndex((part, idx) => part !== b[idx]);
  need(first < 0 || b[first] > a[first], `Version rollback refused: ${current.version} -> ${admitted.version}`);
  if (first < 0) {
    need(json(current.targets) === json(admitted.targets), "Admitted version cannot change asset digests");
  }
  return admitted;
}

export function renderTrailFormula(record) {
  const v = validateTrailRelease(record);
  const mac = v.targets["aarch64-apple-darwin"];
  const linuxX64 = v.targets["x86_64-unknown-linux-gnu"];
  const linuxArm = v.targets["aarch64-unknown-linux-musl"];
  return `# frozen_string_literal: true

# Self-contained trail binary from vaportown/vapor-trail GitHub releases.
# Regenerate with: node tools/vapor-trail-formula.mjs --refresh
class VaporTrail < Formula
  desc "Local coding agent transcript ledger, cache-tier fuel pricing, and forecasts"
  homepage "https://vapor.town/studio#trail"
  url "${mac.url}"
  version "${v.version}"
  sha256 "${mac.sha256}"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "${linuxX64.url}"
      sha256 "${linuxX64.sha256}"
    end
    on_arm do
      url "${linuxArm.url}"
      sha256 "${linuxArm.sha256}"
    end
  end

  def install
    binary = Dir.glob("trail-*").find { |path| File.file?(path) }
    odie "release asset did not contain trail binary" if binary.nil?
    bin.install binary => "trail"
  end

  test do
    assert_match "vapor-trail \#{version}", shell_output("\#{bin}/trail --version")
    assert_match "models.dev", shell_output("\#{bin}/trail --db \#{testpath}/trail.sqlite3 baseline")
  end
end
`;
}

async function fetchLatestFromGitHub(env) {
  const headers = {
    Accept: "application/vnd.github+json",
    "X-GitHub-Api-Version": "2022-11-28",
    "User-Agent": "vaportown-homebrew-tap",
  };
  if (env.GH_TOKEN) headers.Authorization = `Bearer ${env.GH_TOKEN}`;
  const res = await fetch(`https://api.github.com/repos/${REPO}/releases/latest`, {
    signal: AbortSignal.timeout(30000),
    headers,
  });
  need(res.ok, `HTTP ${res.status} fetching ${REPO} latest release`);
  const release = await res.json();
  need(!release.draft && !release.prerelease, "Latest vapor-trail release must be published");
  const version = String(release.tag_name ?? "").replace(/^v/, "");
  need(VERSION_RE.test(version), `Unexpected tag ${release.tag_name}`);
  const targets = {};
  for (const target of TARGETS) {
    const name = `trail-${target}`;
    const asset = (release.assets ?? []).find((a) => a.name === name);
    need(asset, `Missing release asset ${name}`);
    const sha256 = /^sha256:([a-f0-9]{64})$/.exec(asset.digest ?? "")?.[1];
    need(sha256, `Missing sha256 digest on ${name}`);
    targets[target] = { sha256, url: asset.browser_download_url };
  }
  return { schemaVersion: 1, product: "vapor-trail", version, targets };
}

export async function main(args = process.argv.slice(2), env = process.env) {
  const mode = args[0] ?? "--check";
  const catalogPath = resolve("catalog/vapor-trail.json");
  const formulaPath = resolve("Formula/vapor-trail.rb");
  if (mode === "--render") {
    const existing = validateTrailRelease(JSON.parse(await readFile(catalogPath, "utf8")));
    await mkdir(dirname(formulaPath), { recursive: true });
    await writeFile(formulaPath, renderTrailFormula(existing));
    return;
  }
  if (mode === "--refresh") {
    const existing = await readFile(catalogPath, "utf8")
      .then(JSON.parse)
      .catch((e) => (e.code === "ENOENT" ? null : Promise.reject(e)));
    const next = admitTrailUpdate(existing, await fetchLatestFromGitHub(env));
    await mkdir(dirname(catalogPath), { recursive: true });
    await mkdir(dirname(formulaPath), { recursive: true });
    await writeFile(catalogPath, json(next));
    await writeFile(formulaPath, renderTrailFormula(next));
    return;
  }
  need(mode === "--check" && args.length <= 1, "Use --check, --render, or --refresh");
  const existing = validateTrailRelease(JSON.parse(await readFile(catalogPath, "utf8")));
  need(
    (await readFile(formulaPath, "utf8")) === renderTrailFormula(existing),
    "Formula/vapor-trail.rb differs from catalog/vapor-trail.json",
  );
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  await main();
}
