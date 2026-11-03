class Shc < Formula
  desc "Shell Script Compiler"
  homepage "https://neurobin.github.io/shc"
  url "https://github.com/neurobin/shc/archive/refs/tags/4.0.3.tar.gz"
  sha256 "7d7fa6a9f5f53d607ab851d739ae3d3b99ca86e2cb1425a6cab9299f673aee16"
  license "GPL-3.0-or-later"
  head "https://github.com/neurobin/shc.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "43407af6e8185e74c8b3b5de89066b2c513579f74b7c36daee4885878265fed6"
  end

  if OS.ohos?
    # OpenHarmony's /bin/sh (mksh) treats an argv[0] whose basename is "test"
    # as its test builtin, which breaks shc's self-reexec step for wrappers
    # named "test". Use the shell path as argv[0] in generated wrappers.
    patch do
      file "Patches/shc/0001-ohos-shell-argv0.patch"
    end
  end

  def install
    system "./configure", *std_configure_args
    system "make", "install", "prefix=#{prefix}"
    pkgshare.install "test"
  end

  test do
    (testpath/"test.sh").write <<~SH
      #!/bin/sh
      echo hello
      exit 0
    SH
    system bin/"shc", "-f", "test.sh", "-o", "test"
    assert_equal "hello", shell_output("./test").chomp
  end
end
