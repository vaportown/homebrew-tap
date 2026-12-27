# frozen_string_literal: true

class VaporGrid < Formula
  desc "Queue builds locally and send eligible checks to a trusted Mac"
  homepage "https://vapor.town/grid"
  url "https://github.com/vaportown/vapor-grid/archive/159e59dbbeab0ac8eb4ffdafd3afce9fd3d176d3.tar.gz"
  version "20261227"
  sha256 "5649b2eef99c55d0e0b978551107de5fe8ab5107af1c849fffac503b877edfd6"
  license "MIT"

  depends_on arch: :arm64
  depends_on :macos
  depends_on "python@3.15"

  def install
    inreplace "grid.py", "/opt/homebrew/bin/python3", "#{formula_opt_bin("python@3.15")}/python3.15"
    # Grid compares the build tool to its own shim before considering a remote job.
    libexec.install "grid.py", "placement.py", "worker.py", "shim"
    bin.install_symlink libexec/"grid.py" => "vapor-grid"
  end

  test do
    ENV["VAPOR_GRID_STATE"] = testpath/"state"
    ENV["VAPOR_GRID_LOAD"] = "0"
    ENV["VAPOR_GRID_SQUEEZE"] = "0"
    assert_match "Remote checks are off.", shell_output("#{bin}/vapor-grid hosts")
    assert_equal "ready", shell_output("#{bin}/vapor-grid run -- /bin/echo ready").strip
    assert_match "No running or waiting jobs.", shell_output("#{bin}/vapor-grid jobs")
  end
end
