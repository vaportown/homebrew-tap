# frozen_string_literal: true

class VaporGrid < Formula
  desc "Queue commands and run named checks on trusted computers"
  homepage "https://vapor.town/grid"
  version "20261227.2"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.27/vapor-grid-aarch64-apple-darwin"
      sha256 "64f406e7f48668cca30db8f728ca1dd16a32e67cc944821b311abfdcc9c3bfd0"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.27/vapor-grid-x86_64-apple-darwin"
      sha256 "a6d5e452dad707cff1f90a64d202f38450c5e6f73402919d5cee82fd103b0a94"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.27/vapor-grid-aarch64-unknown-linux-musl"
      sha256 "249522ddbca38dbfe737cf83579591e9cc7842722f6131b1e809483a134eb6dd"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.27/vapor-grid-x86_64-unknown-linux-musl"
      sha256 "bb032a89e7d390d41fb253c7cba707812e48ad2032b2da7bdee925801670cb09"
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
    assert_equal "vapor-grid 2026.12.27", shell_output("#{bin}/vapor-grid --version").strip
    assert_match "Remote checks are off.", shell_output("#{bin}/vapor-grid hosts")
    assert_match "No saved checks.", shell_output("#{bin}/vapor-grid check")
    assert_equal "ready", shell_output("#{bin}/vapor-grid run --lane demo -- /bin/echo ready").strip
    system bin/"vapor-grid", "save", "demo", "--", "/bin/echo", "saved"
    assert_equal "saved", shell_output("#{bin}/vapor-grid check demo").strip
    assert_match "No running or waiting jobs.", shell_output("#{bin}/vapor-grid jobs")
  end
end
