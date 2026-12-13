# frozen_string_literal: true

# Generated from catalog/cumulus.json by tools/cumulus-formula.mjs.
class Cumulus < Formula
  desc "Find documentation to review when its sources change"
  homepage "https://vapor.town/cumulus"
  url "https://github.com/vaportown/cumulus/releases/download/v0.6.0/cumulus-aarch64-apple-darwin"
  sha256 "1301beabdeef3f9606a47376ffa2430e3986043852ee2f665a599f66f05ca4c6"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/cumulus/releases/download/v0.6.0/cumulus-x86_64-unknown-linux-musl"
      sha256 "27e92be7ec77fab2c6e79ac46e93ab14caf992338ad23746998e038e2e8139bb"
    end
    on_arm do
      url "https://github.com/vaportown/cumulus/releases/download/v0.6.0/cumulus-aarch64-unknown-linux-musl"
      sha256 "ce8aad4856d24d118cadc30a0b1d1b30527d4001f1f662f369136d1c68ea1201"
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
