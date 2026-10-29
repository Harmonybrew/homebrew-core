class Herdr < Formula
  desc "Agent multiplexer that lives in your terminal"
  homepage "https://herdr.dev"
  url "https://github.com/herdrdev/herdr/archive/refs/tags/v0.9.5.tar.gz"
  sha256 "a2486b09a8153630f6a19e72606ba1c961a6194bce13c09cba67ccce5e4252de"
  license "Apache-2.0"
  revision 2
  head "https://github.com/herdrdev/herdr.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e20e0aab78ea84c0f9692926630841cd9b34d119601dce0affe757f32495ad87"
  end

  depends_on "rust" => :build
  depends_on "zig@0.16" => :build

  if OS.ohos?
    # crates/ghostty-vt/build.rs's Rust-TARGET→zig-target table doesn't know OHOS;
    # map it to Zig's native aarch64-linux-ohos target.
    patch do
      file "Patches/herdr/0001-build-rs-zig-target-ohos.patch"
    end

    # OHOS procfs has no tty foreground group/task children; fall back to
    # tcgetpgrp() on the pane's own PTY master fd for agent detection.
    patch do
      file "Patches/herdr/0002-pane-agent-detection-tcgetpgrp.patch"
    end

    # Same procfs gap in the agent start/prompt gates, which look it up themselves.
    patch do
      file "Patches/herdr/0003-agent-gate-tty-foreground.patch"
    end

    # OHOS also never delivers SIGWINCH on PTY resize, so pane apps never learn
    # about layout changes; notify the foreground group explicitly after resize.
    patch do
      file "Patches/herdr/0004-pty-resize-notify-winch.patch"
    end

    # Use the configured app palette for reverse video when OHOS does not answer OSC 10/11.
    patch do
      file "Patches/herdr/0005-host-theme-fallback.patch"
    end

    # Fix native OHOS ABI builds in dependencies vendored by ghostty-vt.
    patch do
      file "Patches/herdr/0006-ghostty-native-ohos-build.patch"
    end
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
    cd "vendor/libghostty-vt" do
      system "zig", "build", "--fetch=all"
    end
  end

  def install
    system "cargo", "install", *std_cargo_args

    generate_completions_from_executable(bin/"herdr", "completion")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/herdr --version")

    ENV["HOME"] = testpath.to_s
    ENV["XDG_CONFIG_HOME"] = (testpath/"config").to_s
    ENV["XDG_STATE_HOME"] = (testpath/"state").to_s
    ENV["HERDR_CONFIG_PATH"] = (testpath/"config.toml").to_s
    ENV["HERDR_SOCKET_PATH"] = (testpath/"herdr.sock").to_s

    if OS.ohos?
      # OHOS has no isolated per-user temp dir in the test sandbox; keep the
      # server's temp files under testpath.
      ENV["TMPDIR"] = testpath.to_s
    end

    pid = spawn bin/"herdr", "server"
    status = ""
    10.times do
      status = shell_output("#{bin}/herdr status server")
      break if status.include?("status: running")

      sleep 1
    end
    assert_match "status: running", status
    assert_match "version: #{version}", status

    output = shell_output("#{bin}/herdr workspace create --label brew-test --no-focus")
    workspace = JSON.parse(output).dig("result", "workspace")
    assert_equal "brew-test", workspace["label"]

    output = shell_output("#{bin}/herdr workspace list")
    workspaces = JSON.parse(output).dig("result", "workspaces")
    assert_includes workspaces.map { |entry| entry["workspace_id"] }, workspace["workspace_id"]

    if OS.ohos?
      # Exercises the tcgetpgrp fallback: a fake opencode process must show up
      # in the agent list.
      (testpath/"bin").mkpath
      fake_agent = testpath/"bin/opencode"
      fake_agent.write("#!/bin/sh\nsleep 60\n")
      fake_agent.chmod 0755

      output = shell_output("#{bin}/herdr pane list")
      pane_id = JSON.parse(output).dig("result", "panes", 0, "pane_id")
      shell_output("#{bin}/herdr pane run #{pane_id} #{fake_agent}")
      agents = ""
      20.times do
        agents = shell_output("#{bin}/herdr agent list")
        break if agents.include?('"opencode"')

        sleep 1
      end
      assert_match '"opencode"', agents

      assert_match "agent_prompted", shell_output("#{bin}/herdr agent prompt #{pane_id} hello")
    end
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
