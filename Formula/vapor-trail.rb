# frozen_string_literal: true

# Self-contained trail binary from vaportown/vapor-trail GitHub releases.
# Regenerate with: node tools/vapor-trail-formula.mjs --refresh
class VaporTrail < Formula
  desc "Local coding agent transcript ledger, cache-tier fuel pricing, and forecasts"
  homepage "https://vapor.town/studio#trail"
  url "https://github.com/vaportown/vapor-trail/releases/download/v0.2.1/trail-aarch64-apple-darwin"
  version "0.2.1"
  sha256 "832582c5daeabdf643b405388ab2c4db9954c69f82bd165de423c76224d4b96a"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/vapor-trail/releases/download/v0.2.1/trail-x86_64-unknown-linux-gnu"
      sha256 "c78728447fc81ca36982027b9096be12e4b21ef6b216016152dcec7b98acdbb3"
    end
    on_arm do
      url "https://github.com/vaportown/vapor-trail/releases/download/v0.2.1/trail-aarch64-unknown-linux-musl"
      sha256 "98ac75fc232583700ebc8aaf4b6c79f407ba7c59dab22ff3de46a68d675c92c6"
    end
  end

  def install
    binary = Dir.glob("trail-*").find { |path| File.file?(path) }
    odie "release asset did not contain trail binary" if binary.nil?
    bin.install binary => "trail"
  end

  test do
    assert_match "vapor-trail #{version}", shell_output("#{bin}/trail --version")
    assert_match "models.dev", shell_output("#{bin}/trail --db #{testpath}/trail.sqlite3 baseline")
  end
end
