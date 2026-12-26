# frozen_string_literal: true

# Binary distribution of vapor and vapord from vaportown/vapor GitHub releases.
# Regenerate with: node tools/vapor-formula.mjs --refresh
class Vapor < Formula
  desc "Run coding agents in Rex and see which sessions need you"
  homepage "https://vapor.town/"
  url "https://github.com/vaportown/vapor/releases/download/v0.8.5/vapor-v0.8.5-aarch64-apple-darwin.tar.gz"
  sha256 "a511091241a31306c54a039505b2d5494ac33e111dbe4023c0120495a3e7436a"
  license "FSL-1.1-MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.5/vapor-v0.8.5-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "2c9ae39281f88df3423b3fb86d08eedca2b381d897be27f1e9f52678bc2a9a85"
    end
    on_arm do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.5/vapor-v0.8.5-aarch64-unknown-linux-musl.tar.gz"
      sha256 "237131e19b7d35d01620a26c51e0ecd46d792c37e20a72cda6b0363e3c7211f0"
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
