import { test } from "node:test";
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { spawnSync } from "node:child_process";
import { admitUpdate, readCurrent, releaseRecord, renderCask, verifyArchive } from "../tools/yaptake-cask.mjs";

const record = { schemaVersion: 1, product: "yaptake", version: "0.1.0", build: "225", url: `https://yaptake.com/downloads/${"a".repeat(64)}/Yaptake-0.1.0-private.zip`, sha256: "a".repeat(64), length: 42, architecture: "arm64", minimumMacOS: "26.0", edSignature: Buffer.alloc(64).toString("base64") };
const manifest = { schemaVersion: 1, release: { ...record, channel: "preview", notarization: { status: "Accepted", stapleValidated: true, gatekeeperAccepted: true }, sparkle: { length: record.length, edSignature: record.edSignature } } };
const feed = `<rss><channel><item><sparkle:version>225</sparkle:version><sparkle:shortVersionString>0.1.0</sparkle:shortVersionString><sparkle:minimumSystemVersion>26.0</sparkle:minimumSystemVersion><sparkle:hardwareRequirements>arm64</sparkle:hardwareRequirements><enclosure url="${record.url}" length="42" sparkle:edSignature="${record.edSignature}"/></item></channel></rss>`;

const vaporcut = { ...record, build: "226", url: `https://vaporcut.com/downloads/${record.sha256}/VaporCut-${record.version}.zip` };
const active = { ...manifest, release: { ...manifest.release, url: vaporcut.url } };
const updatedFeed = feed.replace("<channel>", "<channel><link>https://vaporcut.com/</link>")
  .replace(record.url, vaporcut.url).replace(">225<", ">226<");

test("the admitted catalog still renders the checked-in cask byte for byte", async () => {
  const source = JSON.parse(await readFile(new URL("../catalog/yaptake.json", import.meta.url), "utf8"));
  assert.equal(renderCask(source), await readFile(new URL("../Casks/yaptake.rb", import.meta.url), "utf8"));
});

test("the cask version uses both app version and build, with user data outside uninstall effects", () => {
  assert.deepEqual(releaseRecord(manifest, feed), record);
  const text = renderCask(record);
  assert(text.includes('version "0.1.0,225"'));
  assert(text.includes('depends_on arch: :arm64')); assert(text.includes('depends_on macos: :tahoe'));
  assert(text.includes('Contents/Helpers/yaptake')); assert(!/zap |uninstall |delete|rmdir|rm_rf/.test(text));
  assert(!text.includes("github.com/hraness/yaptake"));
});

test("the same cask token exposes both VaporCut commands and follows its own feed", () => {
  assert.deepEqual(releaseRecord(active, updatedFeed), vaporcut);
  const text = renderCask(vaporcut);
  assert(text.includes('cask "yaptake"'));
  assert(text.includes('name "VaporCut"'));
  assert(text.includes('homepage "https://vaporcut.com/"'));
  assert(text.includes('url "https://vaporcut.com/appcast.xml"'));
  assert(text.includes('app "VaporCut.app"'));
  assert.deepEqual(text.match(/binary "[^"]+"/g), [
    'binary "#{appdir}/VaporCut.app/Contents/Helpers/vaporcut"',
    'binary "#{appdir}/VaporCut.app/Contents/Helpers/yaptake"',
  ]);
  assert(!/zap |uninstall |delete|rmdir|rm_rf|Yaptake\.app|yaptake\.com/.test(text));
});

test("origin, archive name, version and hash must match even if both inputs agree", () => {
  for (const url of [
    vaporcut.url.replace("vaporcut.com", "yaptake.com"),
    vaporcut.url.replace("VaporCut-", "Yaptake-"),
    vaporcut.url.replace("vaporcut.com", "vaporcut.com.example.org"),
    vaporcut.url.replace("https:", "http:"),
    vaporcut.url.replace("vaporcut.com", "vaporcut.com:443"),
    vaporcut.url.replace(record.sha256, "b".repeat(64)),
    vaporcut.url.replace(record.version, "0.1.1"),
    vaporcut.url.replace(".zip", "-private.zip"),
    vaporcut.url + "?test=1", vaporcut.url + "#fragment",
  ]) {
    assert.throws(() => renderCask({ ...vaporcut, url }), /canonical/);
    assert.throws(() => releaseRecord({ ...active, release: { ...active.release, url } }, updatedFeed.replace(vaporcut.url, url)), /canonical/);
  }
  assert.throws(() => releaseRecord(active, updatedFeed.replace("vaporcut.com", "yaptake.com")), /origin/);
  assert.throws(() => releaseRecord(active, updatedFeed.replace(vaporcut.url, record.url)), /archive/);
  assert.throws(() => releaseRecord(active, updatedFeed.replace(" url=", " data-url=")), /archive/);
  assert.throws(() => releaseRecord(active, updatedFeed.replace(" url=", ' url="https://yaptake.com/" url=')), /Duplicate/);
  assert.throws(() => releaseRecord(active, updatedFeed.replace(record.edSignature, Buffer.alloc(64, 1).toString("base64"))), /signature/);
});

test("an archive named without the signing channel renders the same version-templated URL", () => {
  const plain = { ...record, build: "240", url: record.url.replace("-private.zip", ".zip") };
  assert.deepEqual(releaseRecord({ ...manifest, release: { ...manifest.release, url: plain.url } }, feed.replace(record.url, plain.url).replace(">225<", ">240<")), plain);
  assert(renderCask(plain).includes("/Yaptake-#{version.csv.first}.zip\""));
  assert(renderCask(record).includes("/Yaptake-#{version.csv.first}-private.zip\""));
  assert.throws(() => renderCask({ ...record, url: record.url.replace("-private.zip", "-development.zip") }));
});

test("the Ruby cask resolves the canonical URL and detects builds sharing an app version", () => {
  const ruby = String.raw`
require "json"
require "rexml/document"
class CaskProbe
  attr_reader :download, :check, :strategy_name
  Version = Struct.new(:value) do
    def csv
      value.split(",")
    end
  end
  def version(value = nil)
    value ? @version = Version.new(value) : @version
  end
  def url(value)
    @download = value unless @in_livecheck
  end
  def appdir
    "/Applications"
  end
  def livecheck(&block)
    @in_livecheck = true
    instance_eval(&block)
  ensure
    @in_livecheck = false
  end
  def strategy(name, &block)
    @strategy_name = name
    @check = block
  end
  def method_missing(*)
    nil
  end
end
input = JSON.parse(STDIN.read)
probe = CaskProbe.new
define_singleton_method(:cask) { |_name, &block| probe.instance_eval(&block) }
eval(input.fetch("cask"), TOPLEVEL_BINDING)
puts JSON.generate({ url: probe.download, strategy: probe.strategy_name, versions: input.fetch("feeds").map { |xml| probe.check.call(REXML::Document.new(xml)) } })
`;
  const namespaced = feed.replace("<rss>", '<rss xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">');
  const feeds = [namespaced, namespaced.replace("<sparkle:version>225", "<sparkle:version>226"), namespaced.replace("<sparkle:version>225", "<sparkle:version>bad"), namespaced.replace("<sparkle:shortVersionString>0.1.0", "<sparkle:shortVersionString>")];
  for (const source of [record, vaporcut]) {
    const result = spawnSync("ruby", ["-e", ruby], { encoding: "utf8", timeout: 15000, input: JSON.stringify({ cask: renderCask(source), feeds }) });
    assert.equal(result.status, 0, result.stderr || String(result.error));
    assert.deepEqual(JSON.parse(result.stdout), { url: source.url, strategy: "xml", versions: [["0.1.0,225"], ["0.1.0,226"], [], []] });
  }
});

test("runtime updates refuse a rollback and replacement of an admitted version/build", () => {
  assert.equal(admitUpdate(record, vaporcut), vaporcut);
  assert.throws(() => admitUpdate(record, { ...vaporcut, build: record.build }), /newer build/);
  assert.throws(() => admitUpdate(vaporcut, { ...record, build: "999" }), /Brand rollback/);
  assert.equal(admitUpdate(record, { ...record, build: "226" }).build, "226");
  assert.throws(() => admitUpdate(record, { ...record, build: "224" }), /rollback/);
  const older = { ...record, version: "0.0.9", build: "226", url: record.url.replace("Yaptake-0.1.0", "Yaptake-0.0.9") };
  assert.throws(() => admitUpdate(record, older), /rollback/);
  assert.throws(() => admitUpdate(record, { ...record, length: 43 }), /cannot change/);
});

test("the transition verifies both feeds, then never falls back to the old site", async () => {
  const urls = [];
  const fetchRelease = async (url, options) => {
    assert.equal(options.redirect, "error");
    urls.push(url);
    return new Response(url.endsWith("release.json") ? JSON.stringify(active) : updatedFeed);
  };
  const reads = host => ["release.json", "appcast.xml", "release.json", "appcast.xml"].map(path => `https://${host}/${path}`);
  assert.deepEqual(await readCurrent(fetchRelease, record), vaporcut);
  assert.deepEqual(urls, [...reads("yaptake.com"), ...reads("vaporcut.com")]);
  urls.length = 0;
  assert.deepEqual(await readCurrent(fetchRelease, vaporcut), vaporcut);
  assert.deepEqual(urls, reads("vaporcut.com"));
  const mixed = async (url, options) => url === "https://vaporcut.com/appcast.xml"
    ? new Response(updatedFeed.replace(">226<", ">227<")) : fetchRelease(url, options);
  await assert.rejects(readCurrent(mixed, record), /differs between/);
  const reverted = async url => new Response(url.endsWith("release.json") ? JSON.stringify(manifest) : feed.replace(">225<", ">999<"));
  await assert.rejects(readCurrent(reverted, vaporcut), /Brand rollback/);
});

test("release and appcast must agree on archive, signature, platform and exact build", () => {
  for (const changed of [feed.replace("<sparkle:version>225", "<sparkle:version>bad"), feed.replace('length="42"', 'length="41"'), feed.replace("arm64", "x86_64"), feed.replace(record.url, "https://example.com/app.zip"), feed.replace("</item>", "</item><item></item>"), "<!DOCTYPE rss>" + feed]) assert.throws(() => releaseRecord(manifest, changed));
  assert.throws(() => releaseRecord({ schemaVersion: 1, release: null }, feed), /No active/);
  assert.throws(() => releaseRecord({ ...manifest, release: { ...manifest.release, notarization: { status: "Accepted" } } }, feed), /admission/);
});

test("a changed upstream release cannot be mixed into a refresh", async () => {
  let reads = 0;
  const fake = async (url) => { const value = url.endsWith("release.json") ? JSON.stringify(manifest) : (++reads > 1 ? feed + "\n" : feed); return new Response(value); };
  await assert.rejects(readCurrent(fake), /changed during/);
});

test("archive verification refuses wrong bytes before native installation", async () => {
  const root = await mkdtemp(join(tmpdir(), "yaptake-cask-"));
  try {
    const path = join(root, "app.zip");
    const bytes = Buffer.from("not an admitted app");
    await writeFile(path, bytes);
    await assert.rejects(verifyArchive(path, record), /bounded regular/);
    const sha256 = createHash("sha256").update(bytes).digest("hex");
    for (const source of [record, vaporcut]) {
      const matching = { ...source, length: bytes.length, sha256, url: source.url.replace(source.sha256, sha256) };
      await assert.rejects(verifyArchive(path, matching), /Sparkle signature/);
    }
  } finally { await rm(root, { recursive: true, force: true }); }
});
