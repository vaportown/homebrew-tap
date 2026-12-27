# frozen_string_literal: true

class VaporGrid < Formula
  desc "Queue commands and run named checks on trusted computers"
  homepage "https://vapor.town/grid"
  version "20261227.3"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.27+1/vapor-grid-aarch64-apple-darwin"
      sha256 "1f0e101a380785c433380ff4f6329947ee090050a251e24409381c17bf5ce121"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.27+1/vapor-grid-x86_64-apple-darwin"
      sha256 "c35802c91be1aa51a17a71736db6f7746df1a3619ea64e7fe5a90d959dacfeb0"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.27+1/vapor-grid-aarch64-unknown-linux-musl"
      sha256 "12cc09d45afc346a15bb1022624c47804d65edf3161b2b4ebbaa238907508e64"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.27+1/vapor-grid-x86_64-unknown-linux-musl"
      sha256 "edfe667513675763abc3461b1b968fb229cb8ab8e16dd8b7d94397095b856a36"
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
    assert_equal "vapor-grid 2026.12.27+1", shell_output("#{bin}/vapor-grid --version").strip
    assert_match "Remote checks are off.", shell_output("#{bin}/vapor-grid hosts")
    assert_match "No saved checks.", shell_output("#{bin}/vapor-grid check")
    assert_equal "ready", shell_output("#{bin}/vapor-grid run --lane demo -- /bin/echo ready").strip
    system bin/"vapor-grid", "save", "demo", "--", "/bin/echo", "saved"
    assert_equal "saved", shell_output("#{bin}/vapor-grid check demo").strip
    assert_match "No running or waiting jobs.", shell_output("#{bin}/vapor-grid jobs")
  end
end
