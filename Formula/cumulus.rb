# frozen_string_literal: true

# Generated from catalog/cumulus.json by tools/cumulus-formula.mjs.
class Cumulus < Formula
  desc "Find documentation to review when its sources change"
  homepage "https://vapor.town/cumulus"
  url "https://github.com/vaportown/cumulus/releases/download/v0.5.0/cumulus-aarch64-apple-darwin"
  sha256 "a10d30388af1497ec7de2635150e55c417ba83d848f8b675c142b1244a20a914"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/cumulus/releases/download/v0.5.0/cumulus-x86_64-unknown-linux-musl"
      sha256 "7e4f8396719b49c049e5e3475e6a7462e45f8f2af36c3663ddd82d82b9f5cc30"
    end
    on_arm do
      url "https://github.com/vaportown/cumulus/releases/download/v0.5.0/cumulus-aarch64-unknown-linux-musl"
      sha256 "608e466c39a3fd3805956c519d3119e3e8c033ce2c34e62268e72208f79256c9"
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
    batch = JSON.parse(shell_output("#{bin}/cumulus prepare"))
    batch.fetch("decisions").fetch("platform").merge!("assessment" => "supported", "evidence" => "Linux in targets")
    command = "#{bin}/cumulus record-batch"
    assert_equal "supported", JSON.parse(pipe_output(command, batch.to_json, 0)).dig("platform", "assessment")

    File.write(targets, "macOS")
    assert_empty pipe_output("#{command} 2>error.txt", batch.to_json, 2)
    assert_match "inputs changed", (testpath/"error.txt").read
  end
end
