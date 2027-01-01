# frozen_string_literal: true

class VaporGrid < Formula
  desc "Queue commands and run named checks on trusted computers"
  homepage "https://vapor.town/grid"
  version "20270101.5"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+5/vapor-grid-aarch64-apple-darwin"
      sha256 "85054d3f368d60da153db7f33110ee301e821995ce53fcae2715ae9cfc132d25"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+5/vapor-grid-x86_64-apple-darwin"
      sha256 "3d4ed661d7b01d550b032676bc9fc5c817b94585de26f888cefec17d691665a3"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+5/vapor-grid-aarch64-unknown-linux-musl"
      sha256 "3109e85bc534aa04a1552b3b5f7c68bd946f4657f7a03bbe95ca340040f226ef"
    end
    on_intel do
      url "https://github.com/vaportown/vapor-grid/releases/download/v2027.1.1+5/vapor-grid-x86_64-unknown-linux-musl"
      sha256 "48a9bb787f1441a27ed3f97d0fdaee3ab9d08a1b92f0d7ef3b107aa7a6beee89"
    end
  end

  def install
    binaries = Dir["vapor-grid-*"].select { |file| File.file?(file) }
    odie "Expected one Grid executable" unless binaries.one?
    bin.install binaries.first => "vapor-grid"
  end

  test do
    ENV["VAPOR_GRID_STATE"] = testpath/"state"
    ENV["VAPOR_GRID_LOAD"] = "0"
    ENV["VAPOR_GRID_SQUEEZE"] = "0"
    assert_equal "vapor-grid 2027.1.1+5", shell_output("#{bin}/vapor-grid --version").strip
    assert_match "Remote checks are off.", shell_output("#{bin}/vapor-grid hosts")
    assert_match "No saved checks.", shell_output("#{bin}/vapor-grid check")
    assert_equal "ready", shell_output("#{bin}/vapor-grid run --lane demo -- /bin/echo ready").strip
    system bin/"vapor-grid", "save", "demo", "--", "/bin/echo", "saved"
    assert_equal "saved", shell_output("#{bin}/vapor-grid check demo").strip
    assert_match "No running or waiting jobs.", shell_output("#{bin}/vapor-grid jobs")
  end
end
