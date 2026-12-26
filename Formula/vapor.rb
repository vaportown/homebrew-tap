# frozen_string_literal: true

# Binary distribution of vapor and vapord from vaportown/vapor GitHub releases.
# Regenerate with: node tools/vapor-formula.mjs --refresh
class Vapor < Formula
  desc "Run coding agents in Rex and see which sessions need you"
  homepage "https://vapor.town/"
  url "https://github.com/vaportown/vapor/releases/download/v0.8.7/vapor-v0.8.7-aarch64-apple-darwin.tar.gz"
  sha256 "96c2e44b2bd46b5fe3e25bbe9097dd82d4b40d04e992237374f5ace56835735a"
  license "FSL-1.1-MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.7/vapor-v0.8.7-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "db88961ad116abc15a1779042f59350af1bbcaa7aba766c9dd7d90629c4e2831"
    end
    on_arm do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.7/vapor-v0.8.7-aarch64-unknown-linux-musl.tar.gz"
      sha256 "c61eb369429e4148f245d0a65d3c7c24b72f7a46432a2d2317432497abbc05ca"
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
