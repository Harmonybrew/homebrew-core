class PySpy < Formula
  desc "Sampling profiler for Python programs"
  homepage "https://github.com/benfred/py-spy"
  url "https://github.com/benfred/py-spy/archive/refs/tags/v0.4.3.tar.gz"
  sha256 "dc73c284a54ace20e62cf3f032c98bbdda5e36ae57795d3b0e538cd3ba2eecef"
  license "MIT"
  head "https://github.com/benfred/py-spy.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b881d6ff1a0b1224646c334991a14d165ff01ff445fdf0c04173b2779b634b93"
  end

  depends_on "rust" => :build

  on_linux do
    depends_on "python@3.14" => :test
    # OHOS ships libunwind.a with the _Unwind_* symbols Rust's std needs.
    depends_on "libunwind" unless OS.ohos?
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
    generate_completions_from_executable(bin/"py-spy", "completions")
  end

  test do
    python = OS.mac? ? "python3" : python3

    if OS.ohos? && Process.uid.zero?
      # OHOS test environments run as root, so ptrace is permitted and `record`
      # succeeds instead of printing the unprivileged-user hint. Verify that a
      # real profile is produced in that case.
      system bin/"py-spy", "record", "-o", testpath/"profile.svg", "--",
             python, "-c", "import time; time.sleep(1)"
      assert_path_exists testpath/"profile.svg"
    else
      output = shell_output("#{bin}/py-spy record -- #{python} -c 'import time; time.sleep(1)' 2>&1", 1)
      assert_match "Try running again with elevated permissions by going", output
    end
  end
end
