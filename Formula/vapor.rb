# frozen_string_literal: true

# Binary distribution of vapor and vapord from vaportown/vapor GitHub releases.
# Regenerate with: node tools/vapor-formula.mjs --refresh
class Vapor < Formula
  desc "Run coding agents in Rex and see which sessions need you"
  homepage "https://vapor.town/"
  url "https://github.com/vaportown/vapor/releases/download/v0.8.13/vapor-v0.8.13-aarch64-apple-darwin.tar.gz"
  sha256 "266c3bd80f938a578d73fec9cf6265546048316b6596aa84f1a7853efabd7a08"
  license "FSL-1.1-MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.13/vapor-v0.8.13-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "cbae80e896cac26380feb881551bd4f11355c41830322a7b9db11fce5393fc40"
    end
    on_arm do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.13/vapor-v0.8.13-aarch64-unknown-linux-musl.tar.gz"
      sha256 "a54c6f4fb21520da890a56595850b972ff242742c5e7438b361d7f9f988f8705"
    end
  end

  def install
    %w[vapor vapord].each do |tool|
      found = Dir.glob("**/#{tool}").find { |path| File.file?(path) }
      odie "release archive did not contain #{tool}" if found.nil?
      bin.install found => tool
    end
  end

  test do
    assert_match "vapor #{version}", shell_output("#{bin}/vapor --version")
    assert_match "vapord #{version}", shell_output("#{bin}/vapord --version")
  end
end
