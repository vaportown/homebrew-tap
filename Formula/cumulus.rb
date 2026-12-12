# frozen_string_literal: true

# Generated from catalog/cumulus.json by tools/cumulus-formula.mjs.
class Cumulus < Formula
  desc "Find documentation to review when its sources change"
  homepage "https://vapor.town/cumulus"
  url "https://github.com/vaportown/cumulus/releases/download/v0.2.0/cumulus-aarch64-apple-darwin"
  sha256 "166e3096f35b636d5f2e8a4055f93efbf711c61cd00ca07753526e2221643db9"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/cumulus/releases/download/v0.2.0/cumulus-x86_64-unknown-linux-musl"
      sha256 "87aec363e0e02258bff1054a79b6c0268f5ba095d34789f7deba1f6e612ad934"
    end
    on_arm do
      url "https://github.com/vaportown/cumulus/releases/download/v0.2.0/cumulus-aarch64-unknown-linux-musl"
      sha256 "2dfc0938f471de348774ff049d684aaf8775f40ce2d5321898418e3ec662bbfe"
    end
  end

  def install
    binaries = Dir["cumulus-*"].select { |file| File.file?(file) }
    odie "Expected one Cumulus binary" unless binaries.one?
    bin.install binaries.first => "cumulus"
  end

  test do
    assert_equal version.to_s, shell_output("#{bin}/cumulus --version").strip
    assert_match "cli.platforms", shell_output("#{bin}/cumulus demo")
  end
end
