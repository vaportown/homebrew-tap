# frozen_string_literal: true

# Self-contained trail binary from vaportown/vapor-trail GitHub releases.
# Regenerate with: node tools/vapor-trail-formula.mjs --refresh
class VaporTrail < Formula
  desc "Local coding agent transcript ledger, cache-tier fuel pricing, and forecasts"
  homepage "https://vapor.town/studio#trail"
  url "https://github.com/vaportown/vapor-trail/releases/download/v0.6.20/trail-aarch64-apple-darwin"
  sha256 "72fd95b2c699c03e10732ec8d39a0ee91bd3bf24ab87eccab9f118db7b2aa5cc"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/vapor-trail/releases/download/v0.6.20/trail-x86_64-unknown-linux-gnu"
      sha256 "1d5eede8620450635f8f5aa767e6cd7e73f145c923070d335ec8a618e4e40e01"
    end
    on_arm do
      url "https://github.com/vaportown/vapor-trail/releases/download/v0.6.20/trail-aarch64-unknown-linux-musl"
      sha256 "c2602f547cc46523bf21463c0bd806644d22d145c3bd356ef7b978427cbd628d"
    end
  end

  def install
    binary = Dir.glob("trail-*").find { |path| File.file?(path) }
    odie "release asset did not contain trail binary" if binary.nil?
    bin.install binary => "trail"
  end

  test do
    assert_match "vapor-trail #{version}", shell_output("#{bin}/trail --version")
    assert_match "monthly_api_usd", shell_output("#{bin}/trail --db #{testpath}/trail.sqlite3 baseline")
  end
end
