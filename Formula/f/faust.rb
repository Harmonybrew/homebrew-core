class Faust < Formula
  desc "Functional programming language for real time signal processing"
  homepage "https://faust.grame.fr"
  url "https://github.com/grame-cncm/faust/releases/download/2.88.0/faust-2.88.0.tar.gz"
  sha256 "e4e175cf236924b5b7d4784cbb8c50cc01e211159e169655dd9e6d8f92b871d9"
  license "GPL-2.0-or-later"

  # Upstream creates releases that use a stable tag (e.g., `v1.2.3`) but are
  # labeled as "pre-release" on GitHub before the version is released, so it's
  # necessary to use the `GithubLatest` strategy.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0c2771a187f35c9acc66aa2ffe01b39e9c2e5bae110e88fb96a7f59f79253762"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "libmicrohttpd"
  depends_on "libsndfile"
  depends_on "llvm"

  deny_network_access!

  if OS.ohos?
    # OpenHarmony's musl libc has no pthread_cancel(), so make the OSC thread
    # wrapper use its existing Android fallback instead of failing to compile.
    patch do
      file "Patches/faust/0001-ohos-no-pthread-cancel.patch"
    end
  end

  def install
    if OS.ohos?
      # OHOS clang links libc++ statically by default, while the shared libLLVM
      # loads libc++_shared.so; mixing both copies makes locale facet RTTI
      # disagree and aborts with std::bad_cast.  Build the shared runtime from
      # the `llvm` formula archives so Faust and libLLVM use one libc++.
      libcxx_static = formula_opt_prefix("llvm")/"lib/aarch64-linux-ohos"
      libcxx_runtime = lib/"faust"
      libcxx_runtime.mkpath
      system formula_opt_bin("llvm")/"clang++",
             "-shared", "-fPIC", "-fuse-ld=lld", "-nostdlib++",
             "-Wl,--whole-archive",
             libcxx_static/"libc++_static.a", libcxx_static/"libunwind.a",
             "-Wl,--no-whole-archive", "-lc",
             "-Wl,-soname,libc++_shared.so",
             "-o", libcxx_runtime/"libc++_shared.so"

      ENV.append "LDFLAGS",
                 "-nostdlib++ -L#{libcxx_runtime} -Wl,-rpath,#{libcxx_runtime} " \
                 "-Wl,--no-as-needed -lc++_shared"

      # The bundled Android libsndfile binaries cannot run on OHOS and cannot
      # be code-signed, so drop them from the installed architecture tree.
      rm(Dir["architecture/android/app/lib/libsndfile/lib/*/libsndfile.so"])
    end

    # `brew linkage` doesn't like the pre-built Android libsndfile.so for faust2android.
    # Not an essential feature so just remove it when building arm64 linux in CI.
    if ENV["HOMEBREW_GITHUB_ACTIONS"].present? && OS.linux? && Hardware::CPU.arm?
      rm("architecture/android/app/lib/libsndfile/lib/arm64-v8a/libsndfile.so")
    end

    system "cmake", "-S", "build", "-B", "homebrew_build",
                    "-DC_BACKEND=COMPILER DYNAMIC",
                    "-DCODEBOX_BACKEND=COMPILER DYNAMIC",
                    "-DCPP_BACKEND=COMPILER DYNAMIC",
                    "-DCMAJOR_BACKEND=COMPILER DYNAMIC",
                    "-DCSHARP_BACKEND=COMPILER DYNAMIC",
                    "-DDLANG_BACKEND=COMPILER DYNAMIC",
                    "-DFIR_BACKEND=COMPILER DYNAMIC",
                    "-DINTERP_BACKEND=COMPILER DYNAMIC",
                    "-DJAVA_BACKEND=COMPILER DYNAMIC",
                    "-DJAX_BACKEND=COMPILER DYNAMIC",
                    "-DJULIA_BACKEND=COMPILER DYNAMIC",
                    "-DJSFX_BACKEND=COMPILER DYNAMIC",
                    "-DLLVM_BACKEND=COMPILER DYNAMIC",
                    "-DOLDCPP_BACKEND=COMPILER DYNAMIC",
                    "-DRUST_BACKEND=COMPILER DYNAMIC",
                    "-DTEMPLATE_BACKEND=OFF",
                    "-DWASM_BACKEND=COMPILER DYNAMIC WASM",
                    "-DINCLUDE_EXECUTABLE=ON",
                    "-DINCLUDE_STATIC=OFF",
                    "-DINCLUDE_DYNAMIC=ON",
                    "-DINCLUDE_OSC=OFF",
                    "-DINCLUDE_HTTP=OFF",
                    "-DOSCDYNAMIC=ON",
                    "-DHTTPDYNAMIC=ON",
                    "-DINCLUDE_ITP=OFF",
                    "-DITPDYNAMIC=ON",
                    "-DLINK_LLVM_STATIC=OFF",
                    *std_cmake_args
    system "cmake", "--build", "homebrew_build"
    system "cmake", "--install", "homebrew_build"

    system "make", "--directory=tools/sound2faust", "PREFIX=#{prefix}"
    system "make", "--directory=tools/sound2faust", "install", "PREFIX=#{prefix}"

    # Remove Windows files
    rm(Dir[bin/"*.cmd"])
  end

  test do
    (testpath/"noise.dsp").write <<~FAUST
      import("stdfaust.lib");
      process = no.noise;
    FAUST

    system bin/"faust", "noise.dsp"
  end
end
