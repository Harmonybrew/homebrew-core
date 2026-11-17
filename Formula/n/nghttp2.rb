class Nghttp2 < Formula
  desc "HTTP/2 C Library"
  homepage "https://nghttp2.org/"
  url "https://github.com/nghttp2/nghttp2/releases/download/v1.71.0/nghttp2-1.71.0.tar.gz"
  sha256 "0cdd35ecec77919b4b7b245f87fe8d2216e3d62da854eb0838c594ff058042fc"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "04a3c969ba435d2fc56a93904bedec36d4d85ecd6664a850d410a7e5fbaa681b"
  end

  head do
    url "https://github.com/nghttp2/nghttp2.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "libtool" => :build
  end

  # The OHOS SDK Clang 15 libc++ lacks the C++23 <print> header, so use
  # Homebrew LLVM and carry its libc++ shared runtime in the product.
  depends_on "llvm" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "c-ares"
  depends_on "jemalloc"
  depends_on "libev"
  depends_on "libnghttp2"
  depends_on "openssl@4"

  uses_from_macos "libxml2"

  on_macos do
    depends_on "llvm" => :build if DevelopmentTools.clang_build_version <= 1500
  end

  on_linux do
    depends_on "zlib-ng-compat"
  end

  unless OS.ohos?
    fails_with :clang do
      build 1500
      cause "Requires C++23 <print> header"
    end

    fails_with :gcc do
      version "13"
      cause "Requires C++23 <print> header"
    end
  end

  allow_network_access! :test

  def install
    if OS.ohos?
      llvm = formula_opt_prefix("llvm")
      libcxx = llvm/"lib/aarch64-linux-ohos"
      libcxx_runtime = libexec/"nghttp2"
      libcxx_runtime.mkpath
      cp libcxx/"libc++_shared.so", libcxx_runtime/"libc++_shared.so"

      ENV["CXX"] = "#{formula_opt_bin("llvm")}/clang++"
      ENV["CXXFLAGS"] = "#{ENV["CXXFLAGS"]} -stdlib=libc++ -I#{llvm}/include/c++/v1"
      ENV.append "LDFLAGS", "-L#{libcxx} -L#{libcxx_runtime}"
      ENV.append "LDFLAGS", "-Wl,-rpath,#{libcxx_runtime} -lc++ -lc++abi -lunwind"
      # Bypassing superenv also bypasses the dependency include/library paths.
      ENV["CPATH"] = "#{HOMEBREW_PREFIX}/include"
      ENV["LIBRARY_PATH"] = "#{HOMEBREW_PREFIX}/lib"
    end

    # Don't build nghttp2 library - use the previously built one.
    inreplace "Makefile.in", /(SUBDIRS =) lib/, "\\1"
    inreplace Dir["**/Makefile.in"] do |s|
      # These don't exist in all files, hence audit_result being false.
      s.gsub!(%r{^(LDADD = )\$[({]top_builddir[)}]/lib/libnghttp2\.la}, "\\1-lnghttp2", audit_result: false)
      s.gsub!(%r{\$[({]top_builddir[)}]/lib/libnghttp2\.la}, "", audit_result: false)
    end

    args = %w[
      --disable-silent-rules
      --enable-app
      --disable-examples
      --disable-hpack-tools
      --disable-python-bindings
      --without-systemd
    ]

    system "autoreconf", "--force", "--install", "--verbose" if build.head?
    system "./configure", *args, *std_configure_args
    system "make"
    system "make", "install"
  end

  test do
    system bin/"nghttp", "-nv", "https://nghttp2.org"
    refute_path_exists lib
  end
end
