class Spack < Formula
  desc "Package manager that builds multiple versions and configurations of software"
  homepage "https://spack.io"
  url "https://github.com/spack/spack/archive/refs/tags/v1.2.3.tar.gz"
  sha256 "4be1ecacededdb59a280a88e7fad781beccfa15daf91d11642ff1e7947d90579"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://github.com/spack/spack.git", branch: "develop"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "020b2ef793c5d90b60aba51accc9516249622cd1fe45fee3d7650d64f79beafa"
  end

  if OS.ohos?
    # OpenHarmony has no /etc/os-release, and its top-level /bin is a real
    # directory instead of a symlink to /usr/bin. Both break Spack's host
    # platform and compiler detection.
    patch do
      file "Patches/spack/0001-ohos-operating-system-name.patch"
    end

    patch do
      file "Patches/spack/0002-ohos-root-bin-prefix.patch"
    end
  end

  uses_from_macos "python"

  skip_clean "var/spack/junit-report"

  allow_network_access! :test

  def install
    # Remove Windows files
    rm Dir["bin/*.bat", "bin/*.ps1", "bin/haspywin.py"]
    # Build an `:all` bottle by removing test files
    rm_r "lib/spack/spack/test"

    prefix.install Dir["*"]
    (prefix/"var/spack/junit-report").mkpath
  end

  test do
    ENV["SPACK_USER_CONFIG_PATH"] = testpath
    (testpath/"config.yaml").write <<~YAML
      config:
        install_tree:
          root: #{testpath}/opt/spack
    YAML

    system bin/"spack", "--version"
    assert_match "zlib", shell_output("#{bin}/spack info zlib")
    system bin/"spack", "compiler", "find"
    expected = OS.mac? ? "clang" : "gcc"
    assert_match expected, shell_output("#{bin}/spack compiler list")
  end
end
