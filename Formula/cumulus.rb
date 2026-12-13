# frozen_string_literal: true

# Generated from catalog/cumulus.json by tools/cumulus-formula.mjs.
class Cumulus < Formula
  desc "Find documentation to review when its sources change"
  homepage "https://vapor.town/cumulus"
  url "https://github.com/vaportown/cumulus/releases/download/v0.3.0/cumulus-aarch64-apple-darwin"
  sha256 "a8f5d5b667f0534e996e2da4fa52d2e37f27161437096e7b1f45a1ec6cc7555e"
  license "MIT"

  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    on_intel do
      url "https://github.com/vaportown/cumulus/releases/download/v0.3.0/cumulus-x86_64-unknown-linux-musl"
      sha256 "c669ee7d46d8effb13c5e24625294291ef37ffbf4ff0721c625cd3e061625020"
    end
    on_arm do
      url "https://github.com/vaportown/cumulus/releases/download/v0.3.0/cumulus-aarch64-unknown-linux-musl"
      sha256 "dd098eaefe2fca73675d0fa3b45ac9752e15ef68c880eb7ae05d656261d784ce"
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
