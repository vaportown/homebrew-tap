# frozen_string_literal: true

class VaporGrid < Formula
  desc "Queue commands and run named checks on trusted computers"
  homepage "https://vapor.town/grid"
  version "20261231"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.31/vapor-grid-aarch64-apple-darwin"
      sha256 "c5d576ea6db028b7f114769f3cc20ea8d4ec391de323f7f05f0f0eb8ddb9ba7a"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.31/vapor-grid-x86_64-apple-darwin"
      sha256 "78e94fff017d639c41f3dea60f88eefc974817e2e02237b0503ec7c03021669a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.31/vapor-grid-aarch64-unknown-linux-musl"
      sha256 "da322f37fc007551a74da3aea12994e2bb899a12a75844d7378cadf0914476fa"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2026.12.31/vapor-grid-x86_64-unknown-linux-musl"
      sha256 "2da496336f36a9ea2108a321638259e5935f55373e3c5ce757b73212e0937187"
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
    assert_equal "vapor-grid 2026.12.31", shell_output("#{bin}/vapor-grid --version").strip
    assert_match "Remote checks are off.", shell_output("#{bin}/vapor-grid hosts")
    assert_match "No saved checks.", shell_output("#{bin}/vapor-grid check")
    assert_equal "ready", shell_output("#{bin}/vapor-grid run --lane demo -- /bin/echo ready").strip
    system bin/"vapor-grid", "save", "demo", "--", "/bin/echo", "saved"
    assert_equal "saved", shell_output("#{bin}/vapor-grid check demo").strip
    assert_match "No running or waiting jobs.", shell_output("#{bin}/vapor-grid jobs")
  end
end
