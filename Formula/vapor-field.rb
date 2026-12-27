# frozen_string_literal: true

# Generated from catalog/vapor-field.json by tools/vapor-field-formula.mjs.
class VaporField < Formula
  desc "Share project decisions and reserve files with coding agents"
  homepage "https://vapor.town/field"
  url "https://github.com/vaportown/vapor/releases/download/v0.8.13/vapor-field-v0.8.13-aarch64-apple-darwin.tar.gz"
  sha256 "4216c18907eef1054eb35bd0cb0111c37ac93e305acdfb128370e73dc02d983d"
  license "FSL-1.1-MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.13/vapor-field-v0.8.13-x86_64-unknown-linux-musl.tar.gz"
      sha256 "604f511585befe489f44ec2648dbd12a445aa8008c6da86a65ebb99f5ebaf3f9"
    end
    on_arm do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.13/vapor-field-v0.8.13-aarch64-unknown-linux-musl.tar.gz"
      sha256 "82f98eaf488788737e3555f36eea26d82bf237c99be3db268c5d750ba46aea60"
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
