# frozen_string_literal: true

# Generated from catalog/vapor-field.json by tools/vapor-field-formula.mjs.
class VaporField < Formula
  desc "Share project decisions and reserve files with coding agents"
  homepage "https://vapor.town/field"
  url "https://github.com/vaportown/vapor/releases/download/v0.8.10/vapor-field-v0.8.10-aarch64-apple-darwin.tar.gz"
  sha256 "f58b13ca718a4949907b3e250c1da669fb742127bd08f2d855961428eea76140"
  license "FSL-1.1-MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.10/vapor-field-v0.8.10-x86_64-unknown-linux-musl.tar.gz"
      sha256 "1a570ed32a2e319b84e0872c5158df3521c9919d3d81f7c8210a3c2cbe2bf7e2"
    end
    on_arm do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.10/vapor-field-v0.8.10-aarch64-unknown-linux-musl.tar.gz"
      sha256 "4b3040966b80616ad260d4af46b4a74a0cfb417e7483d8473928025d5bf49cf2"
    end
  end

  def install
    bin.install "vapor-field"
  end

  test do
    assert_equal "vapor-field #{version}", shell_output("#{bin}/vapor-field --version").strip
    system bin/"vapor-field", "--as", "ada", "work", "upload.test", "Test retries.", "--file", "src/upload.rs"
    rows = JSON.parse(shell_output("#{bin}/vapor-field find --file src/upload.rs --json")).fetch("entries")
    assert_equal ["local:ada"], rows.map { |row| row.fetch("session") }
  end
end
