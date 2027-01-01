# frozen_string_literal: true

class VaporGrid < Formula
  desc "Queue commands and run named checks on trusted computers"
  homepage "https://vapor.town/grid"
  version "20270101.3"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+3/vapor-grid-aarch64-apple-darwin"
      sha256 "51dd3bbcaf7675e6416f669fda151b060aaa62104de9973b9c8ef05c69723eb3"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+3/vapor-grid-x86_64-apple-darwin"
      sha256 "73dfbdccbec0e1265e4633e9287b19db58e6821dfa8536f4096a203bd3943d6f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+3/vapor-grid-aarch64-unknown-linux-musl"
      sha256 "5c85b5abb19cbb3417ee44a585e76c9f395b9cd2de32ca4ac6c57f51a1a94145"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+3/vapor-grid-x86_64-unknown-linux-musl"
      sha256 "769792bb68aa9e8a5a0b8c6bf4068c90cf0328a77d64c6f3117398918c62a84d"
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
    assert_equal "vapor-grid 2027.1.1+3", shell_output("#{bin}/vapor-grid --version").strip
    assert_match "Remote checks are off.", shell_output("#{bin}/vapor-grid hosts")
    assert_match "No saved checks.", shell_output("#{bin}/vapor-grid check")
    assert_equal "ready", shell_output("#{bin}/vapor-grid run --lane demo -- /bin/echo ready").strip
    system bin/"vapor-grid", "save", "demo", "--", "/bin/echo", "saved"
    assert_equal "saved", shell_output("#{bin}/vapor-grid check demo").strip
    assert_match "No running or waiting jobs.", shell_output("#{bin}/vapor-grid jobs")
  end
end
