class Kubefwd < Formula
  desc "Bulk port forwarding Kubernetes services for local development"
  homepage "https://kubefwd.com"
  url "https://github.com/txn2/kubefwd/archive/refs/tags/v1.25.18.tar.gz"
  sha256 "5c6e0f7a9407729a0fd948078b259790554eec9a15506c935083e688c3cbf371"
  license "Apache-2.0"
  head "https://github.com/txn2/kubefwd.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c6b25a37026e5a2fc33d646ac2868914472651247ff4eeebceb34cc7d83f7526"
  end

  depends_on "go" => :build

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    ldflags = "-X main.Version=#{version}"
    system "go", "build", *std_go_args(ldflags:), "./cmd/kubefwd"

    generate_completions_from_executable(bin/"kubefwd", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/kubefwd version")

    if OS.ohos? && Process.uid.zero?
      # Homebrew tests run as root in OHOS build environments, but kubefwd only
      # reports its privilege check when it is unprivileged. Run the command
      # under an unprivileged uid so the upstream assertion still exercises the
      # same non-root code path.
      services_log = testpath/"services.log"
      services_pid = spawn(
        { "HOME" => testpath.to_s },
        bin/"kubefwd", "services",
        { uid: 65534, gid: 65534, out: services_log.to_s, err: [:child, :out] },
      )
      Process.wait(services_pid)
      assert_equal 0, $CHILD_STATUS.exitstatus
      assert_match "This program requires superuser privileges to run.", services_log.read
    else
      assert_match "This program requires superuser privileges to run.", shell_output("#{bin}/kubefwd services")
    end

    output_log = testpath/"output.log"
    pid = spawn bin/"kubefwd", "mcp", [:out, :err] => output_log.to_s
    sleep 2
    assert_match "Cannot connect to kubefwd API", output_log.read
  ensure
    if OS.ohos?
      # Do not mask the real test failure with a nil pid when spawning failed.
      if pid
        Process.kill("TERM", pid)
        Process.wait(pid)
      end
    else
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
