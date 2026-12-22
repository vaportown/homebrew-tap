# frozen_string_literal: true

# Generated from catalog/cumulus.json by tools/cumulus-formula.mjs.
class Cumulus < Formula
  desc "Find documentation to review when its sources change"
  homepage "https://vapor.town/cumulus"
  url "https://github.com/vaportown/cumulus/releases/download/v0.18.2/cumulus-aarch64-apple-darwin"
  sha256 "1dc001432bf2b0b93e9f5d7d6e0a896fdadc692869617f8ba0bd60fd390f207e"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/cumulus/releases/download/v0.18.2/cumulus-x86_64-unknown-linux-musl"
      sha256 "163810671877b1ff26be3386de23134af28370a22590bbdd589d9e5ae47e2677"
    end
    on_arm do
      url "https://github.com/vaportown/cumulus/releases/download/v0.18.2/cumulus-aarch64-unknown-linux-musl"
      sha256 "3a748fc53c4003f848f0872a505613d03828d47e1a6b9beae78e33c438758432"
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
