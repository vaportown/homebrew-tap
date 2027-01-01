# frozen_string_literal: true

class VaporGrid < Formula
  desc "Queue commands and run named checks on trusted computers"
  homepage "https://vapor.town/grid"
  version "20270101.2"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+2/vapor-grid-aarch64-apple-darwin"
      sha256 "53020028c2c5d9302944eadd8d72fd1eecdf1932db1a43baa8e13f4c6f6d289b"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+2/vapor-grid-x86_64-apple-darwin"
      sha256 "850ca8cd30e1114b2e4853fe92c4b54dfe733efd3336109de9196fa8270f261f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+2/vapor-grid-aarch64-unknown-linux-musl"
      sha256 "662786ce9e39e89f7d0391bd71a5a6d39f77516bffa8b6ba8e79e5ed7009b060"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+2/vapor-grid-x86_64-unknown-linux-musl"
      sha256 "a36b078d4727175d44482c95b46a2d01dfef6b9be02afb9a0ec86216a41cb088"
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
    assert_equal "vapor-grid 2027.1.1+2", shell_output("#{bin}/vapor-grid --version").strip
    assert_match "Remote checks are off.", shell_output("#{bin}/vapor-grid hosts")
    assert_match "No saved checks.", shell_output("#{bin}/vapor-grid check")
    assert_equal "ready", shell_output("#{bin}/vapor-grid run --lane demo -- /bin/echo ready").strip
    system bin/"vapor-grid", "save", "demo", "--", "/bin/echo", "saved"
    assert_equal "saved", shell_output("#{bin}/vapor-grid check demo").strip
    assert_match "No running or waiting jobs.", shell_output("#{bin}/vapor-grid jobs")
  end
end
