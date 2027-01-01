# frozen_string_literal: true

class VaporGrid < Formula
  desc "Queue commands and run named checks on trusted computers"
  homepage "https://vapor.town/grid"
  version "20270101"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1/vapor-grid-aarch64-apple-darwin"
      sha256 "05d76c8652bd6bc6ec5d0b17b7e17aafbc85e58bc845bb453a8ae08663416970"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1/vapor-grid-x86_64-apple-darwin"
      sha256 "f7ca7f68e002b7120e2ccf73b09e129cf5b8675afed727deac961c7a76f480a7"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1/vapor-grid-aarch64-unknown-linux-musl"
      sha256 "862ec8190790b3f6330617394c0090d053a773a635e78a34be36cede70879642"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1/vapor-grid-x86_64-unknown-linux-musl"
      sha256 "be5848f23cad3d479395632545977aace8375953ee0207b309da07718a10b9ce"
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
    assert_equal "vapor-grid 2027.1.1", shell_output("#{bin}/vapor-grid --version").strip
    assert_match "Remote checks are off.", shell_output("#{bin}/vapor-grid hosts")
    assert_match "No saved checks.", shell_output("#{bin}/vapor-grid check")
    assert_equal "ready", shell_output("#{bin}/vapor-grid run --lane demo -- /bin/echo ready").strip
    system bin/"vapor-grid", "save", "demo", "--", "/bin/echo", "saved"
    assert_equal "saved", shell_output("#{bin}/vapor-grid check demo").strip
    assert_match "No running or waiting jobs.", shell_output("#{bin}/vapor-grid jobs")
  end
end
