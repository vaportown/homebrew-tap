import assert from "node:assert/strict";
import test from "node:test";
import {
  admitVaporUpdate,
  assetUrl,
  renderVaporFormula,
  validateVaporRelease,
} from "../tools/vapor-formula.mjs";
import {
  admitTrailUpdate,
  renderTrailFormula,
  trailAssetUrl,
  validateTrailRelease,
} from "../tools/vapor-trail-formula.mjs";
import {
  admitVaporCaskUpdate,
  caskArchiveUrl,
  renderVaporCask,
} from "../tools/vapor-casks.mjs";

const S1 = "1".repeat(64);
const S2 = "2".repeat(64);
const S3 = "3".repeat(64);

test("vapor-formula validates multi-platform archives and refuses rollbacks or digest drift", () => {
  const record = validateVaporRelease({
    schemaVersion: 1,
    product: "vapor",
    version: "0.7.7",
    targets: {
      "aarch64-apple-darwin": { sha256: S1, url: assetUrl("0.7.7", "aarch64-apple-darwin") },
      "x86_64-unknown-linux-gnu": { sha256: S2, url: assetUrl("0.7.7", "x86_64-unknown-linux-gnu") },
      "aarch64-unknown-linux-musl": { sha256: S3, url: assetUrl("0.7.7", "aarch64-unknown-linux-musl") },
    },
  });
  const ruby = renderVaporFormula(record);
  assert.match(ruby, /class Vapor < Formula/);
  assert.match(ruby, /^  license "FSL-1\.1-MIT"$/m);
  assert.match(ruby, /%w\[vapor vapord\]/);
  assert.throws(
    () =>
      admitVaporUpdate(record, {
        ...record,
        version: "0.7.6",
        targets: {
          "aarch64-apple-darwin": { sha256: S1, url: assetUrl("0.7.6", "aarch64-apple-darwin") },
          "x86_64-unknown-linux-gnu": { sha256: S2, url: assetUrl("0.7.6", "x86_64-unknown-linux-gnu") },
          "aarch64-unknown-linux-musl": { sha256: S3, url: assetUrl("0.7.6", "aarch64-unknown-linux-musl") },
        },
      }),
    /rollback/i,
  );
});

test("vapor-trail-formula renders Formula/vapor-trail.rb and refuses mutated digests", () => {
  const record = validateTrailRelease({
    schemaVersion: 1,
    product: "vapor-trail",
    version: "0.2.1",
    targets: {
      "aarch64-apple-darwin": { sha256: S1, url: trailAssetUrl("0.2.1", "aarch64-apple-darwin") },
      "x86_64-unknown-linux-gnu": { sha256: S2, url: trailAssetUrl("0.2.1", "x86_64-unknown-linux-gnu") },
      "aarch64-unknown-linux-musl": { sha256: S3, url: trailAssetUrl("0.2.1", "aarch64-unknown-linux-musl") },
    },
  });
  const ruby = renderTrailFormula(record);
  assert.match(ruby, /class VaporTrail < Formula/);
  assert.match(ruby, /bin\.install binary => "trail"/);
  assert.throws(
    () =>
      admitTrailUpdate(record, {
        ...record,
        targets: {
          ...record.targets,
          "aarch64-apple-darwin": { sha256: S2, url: trailAssetUrl("0.2.1", "aarch64-apple-darwin") },
        },
      }),
    /cannot change/i,
  );
});

test("vapor-casks renders vapor-app and vapor-browser casks with verified GitHub URLs", () => {
  const appRec = {
    schemaVersion: 1,
    product: "vapor-app",
    version: "0.12.3",
    build: "38",
    sha256: S1,
    url: caskArchiveUrl("vapor-app", "0.12.3"),
  };
  const browserRec = {
    schemaVersion: 1,
    product: "vapor-browser",
    version: "0.7.1",
    build: "15",
    sha256: S2,
    url: caskArchiveUrl("vapor-browser", "0.7.1"),
  };
  assert.match(renderVaporCask(appRec), /cask "vapor-app" do/);
  assert.match(renderVaporCask(appRec), /version "0\.12\.3"/);
  assert.match(renderVaporCask(appRec), /regex\(\/\^v\(\\d\+\\\.\\d\+\\\.\\d\+\)\$\/i\)/);
  assert.match(renderVaporCask(appRec), /strategy :git/);
  assert.match(renderVaporCask(browserRec), /binary "#\{appdir\}\/VaporBrowser\.app\/Contents\/MacOS\/vapor-browser"/);
  assert.doesNotMatch(renderVaporCask(browserRec), /desc ".*macOS.*"/i);
  assert.throws(() => admitVaporCaskUpdate(appRec, { ...appRec, build: "37" }), /rollback/i);
});
