# frozen_string_literal: true

# Generated from catalog/cumulus.json by tools/cumulus-formula.mjs.
class Cumulus < Formula
  desc "Find documentation to review when its sources change"
  homepage "https://vapor.town/cumulus"
  url "https://github.com/vaportown/cumulus/releases/download/v0.11.1/cumulus-aarch64-apple-darwin"
  sha256 "c844e8415aba9275a54d50581bde962171fb7231b72efc1053d67bf5c1914fca"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/cumulus/releases/download/v0.11.1/cumulus-x86_64-unknown-linux-musl"
      sha256 "8f408882f24b5efe742550f3192da7e3cd8e0e3f71172ff577b22a87f339b6c2"
    end
    on_arm do
      url "https://github.com/vaportown/cumulus/releases/download/v0.11.1/cumulus-aarch64-unknown-linux-musl"
      sha256 "328816f4812bb22bba9b5a52fcaa3248b5650db55c168d5f22b316348be72e60"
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
      }}}
    JSON
    guide = testpath/"guide.md"
    guide_text = "<!-- claim[platform] -->\nSupports Linux."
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
    command = "#{bin}/cumulus record-batch"
    assert_equal "supported", JSON.parse(pipe_output(command, batch.to_json, 0)).dig("platform", "assessment")

    File.write(targets, "macOS")
    assert_empty pipe_output("#{command} 2>error.txt", batch.to_json, 2)
    assert_match "inputs changed", (testpath/"error.txt").read
  end
end
