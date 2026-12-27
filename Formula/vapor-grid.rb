# frozen_string_literal: true

class VaporGrid < Formula
  desc "Queue commands and run named checks on trusted computers"
  homepage "https://vapor.town/grid"
  url "https://github.com/vaportown/vapor-grid/archive/7038b9626833585fbfc393932ed7091a61d798c9.tar.gz"
  version "20261227.1"
  sha256 "f8aeec11e20ad480076db921f0a0303f68d51d12fc49b3be97029da5ff90994f"
  license "MIT"

  depends_on arch: :arm64
  depends_on :macos
  depends_on "python@3.15"

  def install
    inreplace "grid.py", "/opt/homebrew/bin/python3", "#{formula_opt_bin("python@3.15")}/python3.15"
    # Grid compares the build tool to its own shim before considering a remote job.
    libexec.install "grid.py", "checks.py", "native.py", "placement.py", "worker.py", "shim"
    bin.install_symlink libexec/"grid.py" => "vapor-grid"
  end

  test do
    ENV["VAPOR_GRID_STATE"] = testpath/"state"
    ENV["VAPOR_GRID_LOAD"] = "0"
    ENV["VAPOR_GRID_SQUEEZE"] = "0"
    assert_match "Remote checks are off.", shell_output("#{bin}/vapor-grid hosts")
    assert_match "No saved checks.", shell_output("#{bin}/vapor-grid check")
    assert_equal "ready", shell_output("#{bin}/vapor-grid run --lane demo -- /bin/echo ready").strip
    (testpath/".config/vapor-grid").mkpath
    (testpath/".config/vapor-grid/checks.json").write <<~JSON
      {"demo":{"cwd":"~","command":["/bin/echo","saved"]}}
    JSON
    assert_equal "saved", shell_output("#{bin}/vapor-grid check demo").strip
    assert_match "No running or waiting jobs.", shell_output("#{bin}/vapor-grid jobs")
  end
end
