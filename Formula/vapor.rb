# frozen_string_literal: true

# Binary distribution of vapor and vapord from vaportown/vapor GitHub releases.
# Regenerate with: node tools/vapor-formula.mjs --refresh
class Vapor < Formula
  desc "Pool coding agent subscriptions and rotate sessions in the same terminal pane"
  homepage "https://vapor.town/harness"
  url "https://github.com/vaportown/vapor/releases/download/v0.7.85/vapor-v0.7.85-aarch64-apple-darwin.tar.gz"
  sha256 "b507d36fcb25f16af50af14c10b9fcd59ce6213b352f13cb6361feee9fca1b48"
  license "FSL-1.1-MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/vapor/releases/download/v0.7.85/vapor-v0.7.85-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "9673b421590b77d15c131d9c34aec210303d790c2532efcf396546f698981a16"
    end
    on_arm do
      url "https://github.com/vaportown/vapor/releases/download/v0.7.85/vapor-v0.7.85-aarch64-unknown-linux-musl.tar.gz"
      sha256 "ecd54c664f4bd66b7d149c23dc1d9d07f16c06c40faa5c39d447529226b83eda"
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
