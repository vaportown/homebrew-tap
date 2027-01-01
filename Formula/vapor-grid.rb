# frozen_string_literal: true

class VaporGrid < Formula
  desc "Queue commands and run named checks on trusted computers"
  homepage "https://vapor.town/grid"
  version "20270101.4"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+4/vapor-grid-aarch64-apple-darwin"
      sha256 "5eab11a67a17292b2371d70eeb1387ae90aa89a24d10e95d0282beb97f560d9b"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+4/vapor-grid-x86_64-apple-darwin"
      sha256 "32ee431257772ee3e50ccdafc2b4ddff6839870fe960840a1bc5c7b0e7ae243f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+4/vapor-grid-aarch64-unknown-linux-musl"
      sha256 "cfb0c9160771def7fea18a388cbeec2aaf0fb94ebf3452f14f00c392684ac8f0"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+4/vapor-grid-x86_64-unknown-linux-musl"
      sha256 "7d05da1a1ced7709ea43575d36d27f36b5f406ded3e7140cf2eb8696837a8478"
    end
  end

  def install
    binaries = Dir["vapor-grid-*"].select { |file| File.file?(file) }
    odie "Expected one Grid executable" unless binaries.one?
    bin.install binaries.first => "vapor-grid"
  end

  test do
    ENV["VAPOR_GRID_STATE"] = testpath/"state"
    ENV["VAPOR_GRID_LOAD"] = "0"
    ENV["VAPOR_GRID_SQUEEZE"] = "0"
    assert_equal "vapor-grid 2027.1.1+4", shell_output("#{bin}/vapor-grid --version").strip
    assert_match "Remote checks are off.", shell_output("#{bin}/vapor-grid hosts")
    assert_match "No saved checks.", shell_output("#{bin}/vapor-grid check")
    assert_equal "ready", shell_output("#{bin}/vapor-grid run --lane demo -- /bin/echo ready").strip
    system bin/"vapor-grid", "save", "demo", "--", "/bin/echo", "saved"
    assert_equal "saved", shell_output("#{bin}/vapor-grid check demo").strip
    assert_match "No running or waiting jobs.", shell_output("#{bin}/vapor-grid jobs")
  end
end
