# frozen_string_literal: true

# Generated from catalog/cumulus.json by tools/cumulus-formula.mjs.
class Cumulus < Formula
  desc "Find documentation to review when its sources change"
  homepage "https://vapor.town/cumulus"
  url "https://github.com/vaportown/cumulus/releases/download/v0.6.1/cumulus-aarch64-apple-darwin"
  sha256 "8f416e683599599b06f2d5bba0ad2e76b5972d5da686bda4909f2e8d5212a493"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/cumulus/releases/download/v0.6.1/cumulus-x86_64-unknown-linux-musl"
      sha256 "333b87070ac200052ebf7168a9f1633f6bbba5f20b538623bc315be842aac5dd"
    end
    on_arm do
      url "https://github.com/vaportown/cumulus/releases/download/v0.6.1/cumulus-aarch64-unknown-linux-musl"
      sha256 "d775402eec2e58977151dae916cac194460ebe9290d236996fd5414f98120c0f"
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
        "statement":"Supports Linux","review":"Read targets","sources":[{"path":"targets"}]
      }}}
    JSON
    (testpath/"guide.md").write("<!-- claim[platform] -->\nSupports Linux.")
    targets = testpath/"targets"
    targets.write("Linux")
    (testpath/"cumulus.tests.json").write <<~JSON
      {"version":1,"cases":{"replace-linux":{
        "path":"targets","before":"Linux","after":"macOS","expect":["platform"]
      }}}
    JSON
    result = JSON.parse(shell_output("#{bin}/cumulus test --json")).fetch(0)
    assert_equal ["platform"], result.fetch("affected")
    assert_equal "Linux", targets.read

    batch = JSON.parse(shell_output("#{bin}/cumulus prepare"))
    batch.fetch("decisions").fetch("platform").merge!("assessment" => "supported", "evidence" => "Linux in targets")
    command = "#{bin}/cumulus record-batch"
    assert_equal "supported", JSON.parse(pipe_output(command, batch.to_json, 0)).dig("platform", "assessment")

    File.write(targets, "macOS")
    assert_empty pipe_output("#{command} 2>error.txt", batch.to_json, 2)
    assert_match "inputs changed", (testpath/"error.txt").read
  end
end
