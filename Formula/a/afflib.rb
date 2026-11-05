class Afflib < Formula
  desc "Advanced Forensic Format"
  homepage "https://github.com/sshock/AFFLIBv3"
  url "https://github.com/sshock/AFFLIBv3/archive/refs/tags/v3.7.23.tar.gz"
  sha256 "b09334cd690ebe28ef182b00b59a426db662417b90bb9fd4985b11df5654fca4"
  license all_of: [
    "BSD-4-Clause", # AFFLIB 2.0a14 and before
    :public_domain, # contributions after 2.0a14

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "40c1b40a7904b7ec1a6793982701982df495731343bd4a57e39f32626ba52052"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c87d93e8cebd67bf53602ef2cf35cd789234dbf53e6545ac1f2ced624ccf5dfa"
  end
  ]

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build
  depends_on "pkgconf" => :build
  depends_on "python@3.15" => [:build, :test] # for bindings, avoid runtime dependency due to `expat`
  depends_on "openssl@4"

  uses_from_macos "curl"
  uses_from_macos "expat"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  # For `pip`
  allow_network_access! :build

  def install
    # BSD-4-Clause is GPL-incompatible so cannot be linked to GPL readline
    # https://www.gnu.org/licenses/gpl-faq.html#OrigBSD
    # https://src.fedoraproject.org/rpms/afflib/blob/f43/f/afflib.spec#_36-38
    odie "readline cannot be a dependency!" if deps.map(&:name).include?("readline")
    ENV["ac_cv_lib_readline_readline"] = "no" unless OS.mac?

    system "autoreconf", "--force", "--install", "--verbose"

    if OS.ohos?
      # OHOS uses a musl libc that does not implement POSIX AIO (aio_read,
      # aio_write, ...), which the optional bundled QEMU image drivers require.
      system "./configure", "--disable-fuse",
                            "--disable-python",
                            "--disable-silent-rules",
                            "--enable-s3",
                            "--disable-qemu",
                            *std_configure_args
    else
      system "./configure", "--disable-fuse",
                            "--disable-python",
                            "--disable-silent-rules",
                            "--enable-s3",
                            *std_configure_args
    end
    system "make", "install"

    # We install Python bindings with pip rather than `./configure --enable-python` to avoid
    # managing Setuptools dependency and modifying Makefile to work around our sysconfig patch.
    # As a side effect, we need to imitate the Makefile and provide paths to headers/libraries.
    ENV.append_to_cflags "-I#{include}"
    ENV.append "LDFLAGS", "-L#{lib}"

    system python3, "-m", "pip", "install", *std_pip_args(build_isolation: true), "./pyaff"
  end

  test do
    system bin/"affcat", "-v"

    system python3, "-c", "import pyaff"
  end
end
