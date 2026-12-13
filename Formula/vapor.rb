# frozen_string_literal: true

# Binary distribution of vapor and vapord from vaportown/vapor GitHub releases.
# Regenerate with: node tools/vapor-formula.mjs --refresh
class Vapor < Formula
  desc "Pool coding agent subscriptions and rotate sessions in the same terminal pane"
  homepage "https://vapor.town/harness"
  url "https://github.com/vaportown/vapor/releases/download/v0.7.7/vapor-v0.7.7-aarch64-apple-darwin.tar.gz"
  sha256 "60f383ca0f4b57710d53aac253cdfaa72f8a8564de6bfb5f8ae3aa88254cebe9"
  license "FSL-1.1-MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/vapor/releases/download/v0.7.7/vapor-v0.7.7-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "02b7e27f5b8fd4cbe521bef21ca8f1dc1987c73f30bd6d3f3bd5380d2f082b1e"
    end
    on_arm do
      url "https://github.com/vaportown/vapor/releases/download/v0.7.7/vapor-v0.7.7-aarch64-unknown-linux-musl.tar.gz"
      sha256 "b41105b11035b9dd32c3885fd8e24e678f9de961647413d67764493d5e5e3efb"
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
