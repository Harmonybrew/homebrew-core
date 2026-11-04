class Trippy < Formula
  desc "Network diagnostic tool, inspired by mtr"
  homepage "https://trippy.rs/"
  url "https://github.com/fujiapple852/trippy/archive/refs/tags/0.13.0.tar.gz"
  sha256 "72e598d2e0b947e8bc46706021c511f169b7e7634a734c326e492e0f30725c35"
  license "Apache-2.0"
  head "https://github.com/fujiapple852/trippy.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ab53cfc89bcbcea516a828f1c4be7f953beaefb6ce265d53d8a3b41aaea74958"
  end

  depends_on "rust" => :build

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args(path: "crates/trippy")

    generate_completions_from_executable(bin/"trip", "--generate")
  end

  test do
    # https://github.com/fujiapple852/trippy#privileges
    expected = "Error: privileges are required"
    if OS.ohos? && Process.uid.zero?
      # OHOS test environments run Homebrew as root, so trippy passes its
      # raw-socket privilege check and then fails to open the TUI without a
      # controlling terminal. Re-run the same check as an unprivileged UID
      # so the privilege error path is still exercised.
      require "open3"
      output, status = Open3.capture2e("#{bin}/trip", "brew.sh", uid: 65_534, gid: 65_534)
      assert_equal 1, status.exitstatus
    else
      output = shell_output("#{bin}/trip brew.sh 2>&1", 1)
    end
    assert_match expected, output

    assert_match "trip #{version}", shell_output("#{bin}/trip --version")
  end
end
