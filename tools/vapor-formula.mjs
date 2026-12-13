#!/usr/bin/env node
// Keep Formula/vapor.rb synchronized with catalog/vapor.json and vaportown/vapor GitHub releases.
import { mkdir, readFile, writeFile } from "node:fs/promises";
import { dirname, resolve } from "node:path";
import { pathToFileURL } from "node:url";

const REPO = "vaportown/vapor";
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

export function assetUrl(version, target) {
  return `https://github.com/${REPO}/releases/download/v${version}/vapor-v${version}-${target}.tar.gz`;
}

export function validateVaporRelease(manifest) {
  need(
    manifest?.schemaVersion === 1 &&
      manifest.product === "vapor" &&
      typeof manifest.version === "string" &&
      VERSION_RE.test(manifest.version),
    "Invalid vapor release version",
  );
  need(manifest.targets && typeof manifest.targets === "object", "Missing vapor targets");
  const out = { schemaVersion: 1, product: "vapor", version: manifest.version, targets: {} };
  for (const target of TARGETS) {
    const entry = manifest.targets[target];
    need(entry && SHA_RE.test(entry.sha256 ?? ""), `Missing valid sha256 for ${target}`);
    const expectedUrl = assetUrl(manifest.version, target);
    need(entry.url === expectedUrl, `Unexpected archive URL for ${target}: ${entry.url}`);
    out.targets[target] = { sha256: entry.sha256, url: expectedUrl };
  }
  return out;
}

export function admitVaporUpdate(previous, next) {
  const admitted = validateVaporRelease(next);
  if (!previous) return admitted;
  const current = validateVaporRelease(previous);
  const a = current.version.split(".").map(Number);
  const b = admitted.version.split(".").map(Number);
  const first = a.findIndex((part, idx) => part !== b[idx]);
  need(first < 0 || b[first] > a[first], `Version rollback refused: ${current.version} -> ${admitted.version}`);
  if (first < 0) {
    need(json(current.targets) === json(admitted.targets), "Admitted version cannot change archive digests");
  }
  return admitted;
}

export function renderVaporFormula(record) {
  const v = validateVaporRelease(record);
  const mac = v.targets["aarch64-apple-darwin"];
  const linuxX64 = v.targets["x86_64-unknown-linux-gnu"];
  const linuxArm = v.targets["aarch64-unknown-linux-musl"];
  return `# frozen_string_literal: true

# Binary distribution of vapor and vapord from vaportown/vapor GitHub releases.
# Regenerate with: node tools/vapor-formula.mjs --refresh
class Vapor < Formula
  desc "Pool coding agent subscriptions and rotate sessions in the same terminal pane"
  homepage "https://vapor.town/harness"
  url "${mac.url}"
  sha256 "${mac.sha256}"
  license "FSL-1.1-MIT"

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
    %w[vapor vapord].each do |tool|
      found = Dir.glob("**/\#{tool}").find { |path| File.file?(path) }
      odie "release archive did not contain \#{tool}" if found.nil?
      bin.install found => tool
    end
  end

  test do
    assert_match "vapor \#{version}", shell_output("\#{bin}/vapor --version")
    assert_match "vapord \#{version}", shell_output("\#{bin}/vapord --version")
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
  need(!release.draft && !release.prerelease, "Latest vapor release must be published");
  const version = String(release.tag_name ?? "").replace(/^v/, "");
  need(VERSION_RE.test(version), `Unexpected tag ${release.tag_name}`);
  const targets = {};
  for (const target of TARGETS) {
    const name = `vapor-v${version}-${target}.tar.gz`;
    const asset = (release.assets ?? []).find((a) => a.name === name);
    need(asset, `Missing release asset ${name}`);
    const sha256 = /^sha256:([a-f0-9]{64})$/.exec(asset.digest ?? "")?.[1];
    need(sha256, `Missing sha256 digest on ${name}`);
    targets[target] = { sha256, url: asset.browser_download_url };
  }
  return { schemaVersion: 1, product: "vapor", version, targets };
}

export async function main(args = process.argv.slice(2), env = process.env) {
  const mode = args[0] ?? "--check";
  const catalogPath = resolve("catalog/vapor.json");
  const formulaPath = resolve("Formula/vapor.rb");
  if (mode === "--render") {
    const existing = validateVaporRelease(JSON.parse(await readFile(catalogPath, "utf8")));
    await mkdir(dirname(formulaPath), { recursive: true });
    await writeFile(formulaPath, renderVaporFormula(existing));
    return;
  }
  if (mode === "--refresh") {
    const existing = await readFile(catalogPath, "utf8")
      .then(JSON.parse)
      .catch((e) => (e.code === "ENOENT" ? null : Promise.reject(e)));
    const next = admitVaporUpdate(existing, await fetchLatestFromGitHub(env));
    await mkdir(dirname(catalogPath), { recursive: true });
    await mkdir(dirname(formulaPath), { recursive: true });
    await writeFile(catalogPath, json(next));
    await writeFile(formulaPath, renderVaporFormula(next));
    return;
  }
  need(mode === "--check" && args.length <= 1, "Use --check, --render, or --refresh");
  const existing = validateVaporRelease(JSON.parse(await readFile(catalogPath, "utf8")));
  need(
    (await readFile(formulaPath, "utf8")) === renderVaporFormula(existing),
    "Formula/vapor.rb differs from catalog/vapor.json",
  );
}

if (process.argv[1] && import.meta.url === pathToFileURL(resolve(process.argv[1])).href) {
  await main();
}
