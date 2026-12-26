# frozen_string_literal: true

# Binary distribution of vapor and vapord from vaportown/vapor GitHub releases.
# Regenerate with: node tools/vapor-formula.mjs --refresh
class Vapor < Formula
  desc "Run coding agents in Rex and see which sessions need you"
  homepage "https://vapor.town/"
  url "https://github.com/vaportown/vapor/releases/download/v0.8.10/vapor-v0.8.10-aarch64-apple-darwin.tar.gz"
  sha256 "62749f705f6249f3a9b94bf2353187ee94127e8af1739b01f82e51e0ac761e4a"
  license "FSL-1.1-MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.10/vapor-v0.8.10-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "b27b22c24e918287f55bf5f635d9a11b9c70872f6a659b14b308aabe85001d69"
    end
    on_arm do
      url "https://github.com/vaportown/vapor/releases/download/v0.8.10/vapor-v0.8.10-aarch64-unknown-linux-musl.tar.gz"
      sha256 "b3042cb04c79883b65c29af12eb138c14c8d5f2ca1f7e0907249a60c622d9a6a"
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
