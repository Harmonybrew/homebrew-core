class Sbcl < Formula
  desc "Steel Bank Common Lisp system"
  homepage "https://www.sbcl.org/"
  url "https://downloads.sourceforge.net/project/sbcl/sbcl/2.6.10/sbcl-2.6.10-source.tar.bz2"
  sha256 "c23eac1d0aa9ae0add7eb741f3c91b816f5ce216147f37b99da1578e5261b17c"
  license all_of: [:public_domain, "MIT", "Xerox", "BSD-3-Clause"]
  compatibility_version 9
  head "https://git.code.sf.net/p/sbcl/sbcl.git", branch: "master"

  livecheck do
    url "https://sourceforge.net/projects/sbcl/rss?path=/sbcl"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ba05ecefa9d98f29f1ba05deb4104afca75f6b7d6a3c9363841fd868f7c2fe13"
  end

  depends_on "ecl" => :build
  depends_on "zstd"

  # Stop passing raw SAPs through the arm64 fixed-args convention, which miscompiles
  # UTF-8 c-string reads and hangs multi-process dependents (e.g. acl2, fricas).
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/387bb81ddd33238404a43182d6daf36de73247e9/Patches/sbcl/revert-utf8-c-string-simd-regression.patch"

    sha256 "89064accb90cf6877655074b2466a8a95444c89beec3aff8c8b5af8415d034ce"
    type :unofficial
  end

  if OS.ohos?
    # make-config.sh picks the target from uname(1). Homebrew's OHOS userland
    # reports Linux, so teach the build the OHOS flavour explicitly.
    patch do
      file "Patches/sbcl/0001-ohos-set-target-flavor.patch"
    end

    # The OHOS kernel rejects file-backed PROT_EXEC mappings, which prevents
    # the runtime from loading its core; fall back to an anonymous mapping.
    patch do
      file "Patches/sbcl/0002-ohos-core-load-anonymous-fallback.patch"
    end

    # GET-PROCESSES-STATUS-CHANGES is still undefined in the cold core; a
    # spurious SIGCHLD would otherwise hang the build after warm init.
    patch do
      file "Patches/sbcl/0003-ohos-guard-sigchld-handler.patch"
    end

    # The OHOS seccomp policy kills processes that call close_range(2), which
    # breaks RUN-PROGRAM; use the close() fallback instead.
    patch do
      file "Patches/sbcl/0004-ohos-disable-close-range.patch"
    end
  end

  def install
    # Remove non-ASCII values from environment as they cause build failures
    # More information: https://bugs.gentoo.org/show_bug.cgi?id=174702
    ENV.delete_if do |_, value|
      ascii_val = value.dup
      ascii_val.force_encoding("ASCII-8BIT") if ascii_val.respond_to? :force_encoding
      ascii_val =~ /[\x80-\xff]/n
    end

    if OS.ohos?
      # Report the OHOS target flavour even though uname says Linux.
      ENV["SBCL_OS_FLAVOR"] = "ohos"
      # OHOS clang defaults to emulated TLS, while SBCL's aarch64 assembly
      # uses native ELF TLS; without this the runtime fails to link.
      ENV.append_to_cflags "-fno-emulated-tls"
      # OHOS: dlopen'd modules must resolve symbols from the sbcl runtime.
      ENV.append "LDFLAGS", "-Wl,-z,global"
    end

    xc_cmdline = "ecl --norc"

    args = [
      "--prefix=#{prefix}",
      "--xc-host=#{xc_cmdline}",
      "--with-sb-core-compression",
      "--with-sb-ldb",
      "--with-sb-thread",
    ]

    ENV["SBCL_MACOSX_VERSION_MIN"] = MacOS.version.to_s if OS.mac?
    system "./make.sh", *args

    ENV["INSTALL_ROOT"] = prefix
    system "sh", "install.sh"

    # Install sources
    bin.env_script_all_files libexec/"bin",
                             SBCL_SOURCE_ROOT: pkgshare/"src",
                             SBCL_HOME:        lib/"sbcl"
    pkgshare.install %w[contrib src]
    (lib/"sbcl/sbclrc").write <<~LISP
      (setf (logical-pathname-translations "SYS")
        '(("SYS:SRC;**;*.*.*" #p"#{pkgshare}/src/**/*.*")
          ("SYS:CONTRIB;**;*.*.*" #p"#{pkgshare}/contrib/**/*.*")))
    LISP
  end

  test do
    (testpath/"simple.sbcl").write <<~LISP
      (write-line (write-to-string (+ 2 2)))
    LISP
    output = shell_output("#{bin}/sbcl --script #{testpath}/simple.sbcl")
    assert_equal "4", output.strip
  end
end
