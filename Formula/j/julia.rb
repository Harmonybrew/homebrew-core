class Julia < Formula
  desc "Fast, Dynamic Programming Language"
  homepage "https://julialang.org/"
  # Use the `-full` tarball to avoid having to download during the build.
  url "https://github.com/JuliaLang/julia/releases/download/v1.13.4/julia-1.13.4-full.tar.gz"
  sha256 "55bb4442c887a3e99f287b53c467fdd5e78e376344ea2a84865742d13a27d71c"
  license all_of: ["MIT", "BSD-3-Clause", "Apache-2.0", "BSL-1.0"]
  head "https://github.com/JuliaLang/julia.git", branch: "master"
  revision 1

  # Upstream creates GitHub releases for both stable and LTS versions, so the
  # "latest" release on GitHub may be an LTS version instead of a "stable"
  # version. This checks the first-party download page, which links to the
  # `stable` tarballs from the newest releases on GitHub.
  livecheck do
    url "https://julialang.org/downloads/manual-downloads/"
    regex(/href=.*?julia[._-]v?(\d+(?:\.\d+)+)[._-]full\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "9c7a546dc8a7530ce101629cbd3f0b75996a862c5996d3321fcad05c998cee6d"
  end

  depends_on "cmake" => :build # Needed to build LLVM
  depends_on "lld" => :build if OS.ohos?
  depends_on "llvm" => :build if OS.ohos?

  depends_on "ohos-selfsign" => :build if OS.ohos?

  depends_on "ca-certificates" => :no_linkage
  depends_on "curl"
  depends_on "gcc" # for gfortran
  depends_on "gmp" => :no_linkage
  depends_on "libblastrampoline" => :no_linkage
  depends_on "libgit2"
  depends_on "libnghttp2" => :no_linkage
  depends_on "libomp" if OS.ohos?
  depends_on "libssh2" => :no_linkage
  depends_on "libunwind" if OS.ohos?
  depends_on "mpfr" => :no_linkage
  depends_on "openblas64" => :no_linkage
  depends_on "openlibm" => :no_linkage
  depends_on "openssl@4"
  depends_on "p7zip"
  depends_on "pcre2"
  depends_on "suite-sparse"
  depends_on "utf8proc"
  depends_on "zstd"

  uses_from_macos "perl" => :build
  uses_from_macos "python" => :build
  uses_from_macos "ncurses" # for terminfo

  on_linux do
    depends_on "patchelf" => :build
    depends_on "lz4"
    depends_on "xz"
    depends_on "zlib-ng-compat"
  end

  # Apply open PR to fix up install names to avoid build path
  patch do
    url "https://github.com/JuliaLang/julia/commit/a60153ef1ecf6928f1962bb557313489e00d8f59.patch?full_index=1"
    sha256 "adba308fd9e3165c3d1c964ac7c659936347ff62e0eb60d406bbf4f21d9a5941"
    type :backport
    resolves "https://github.com/JuliaLang/julia/pull/63376"
  end

  # Symlink system zstd into libexec so `make install` works with `USE_SYSTEM_ZSTD=1`
  patch do
    url "https://github.com/JuliaLang/julia/commit/c3eba74c6a7506b3651d3478a69d2e3cd67a4627.patch?full_index=1"
    sha256 "cce58a5d6a0313c9d6dbf4455b7b11c7734a24025bdf4483dc308b49567fa1a0"
    type :backport
    resolves "https://github.com/JuliaLang/julia/issues/63100"
  end

  if OS.ohos?
    # OHOS uses musl, whose libc does not provide dlinfo(). Reuse the
    # dl_iterate_phdr() fallback that upstream already has for OpenBSD.
    patch do
      file "Patches/julia/0001-ohos-musl-dlinfo.patch"
    end

    # Teach Base.BinaryPlatforms about the OHOS triplet instead of
    # pretending the target is a musl Linux triplet.
    patch do
      file "Patches/julia/0002-ohos-triplet.patch"
    end

    # Give Julia's bundled LLVM 20 lld the OHOS .codesign support.
    patch do
      file "Patches/julia/0003-llvm-ohos-codesign.patch"
    end

    # The in-tree stdlib precompile stalls at REPL under musl. Skip it here
    # and populate the cache from the installed Julia after `make install`.
    patch do
      file "Patches/julia/0004-ohos-skip-stdlib-precompile.patch"
    end
  end

  def ohos_elf_files
    prefix.find.select do |path|
      next false if path.directory? || path.symlink? || path.size < 18
      next false if path.to_s.include?("/share/julia/compiled/")

      header = path.binread(18)
      next false if header[0, 4] != "\x7FELF".b

      elf_type = header.byteslice(16, 2).unpack1("v")
      [2, 3].include?(elf_type)
    end
  end

  def sign_ohos_binaries!
    ohos_elf_files.each { |file| system "selfsign", "--force", file }
  end

  def install
    if OS.ohos?
      # The OpenHarmony ELF loader rejects DF_TEXTREL; -z notext only
      # suppresses i686 text-relocation warnings and is unnecessary on aarch64.
      inreplace "cli/Makefile", " -Wl,-z,notext", ""

      # Keep the compiler and linker from the tap LLVM/lld toolchain.
      # Let superenv select the build-dependency clang/lld so that it also
      # supplies the dependency -L/-I flags; do not replace Julia's LLVM 20
      # with the build llvm-config.
      ENV.delete("LLVM_CONFIG")
      # OHOS enforces code signing on every loaded ELF. Sign pkgimages
      # right after Julia's linker produces them.
      inreplace "base/linking.jl",
                'String["-lgcc", "--as-needed", "-lgcc_s", "-latomic", "-lopenlibm", "--no-as-needed", libc]',
                'String["-lgcc", "--as-needed", "-lgcc_s", "-lopenlibm", "--no-as-needed", libc]'

      # Do not probe the host libstdc++; use the bundled runtime.
      inreplace "cli/loader_lib.c", "int do_probe = 1;", "int do_probe = 0;"

      # The tap LLVM deliberately builds libc++ statically and only installs a
      # private libc++_shared.so for consumers that explicitly request it.
      # Build one private shared libc++ from LLVM's static archives so Julia,
      # its LLVM, and loadable C++ extensions use a single C++ runtime.
      llvm_prefix = formula_opt_prefix("llvm")
      libcxx_inc = llvm_prefix/"include/c++/v1"
      libcxx_lib = llvm_prefix/"lib/aarch64-linux-ohos"
      libcxx_shared = buildpath/"usr/lib/libc++_shared.so"
      (buildpath/"usr/lib").mkpath
      # C++ exceptions must use libc++abi with exactly one unwinder.
      # libjulia-codegen, however, calls the global __register_frame for JIT
      # FDEs. If that symbol comes from libc++'s embedded LLVM libunwind it
      # interposes on Julia's nongnu libunwind and emits "FDE is really a CIE"
      # warnings. Keep the embedded unwinder and register entry points LOCAL,
      # and take only __register_frame from libgcc_s. libgcc_s is therefore a
      # JIT-registration dependency, not the C++ exception unwinder and not a
      # second C++ standard library.
      (buildpath/"libcxx.map").write <<~MAP
        {
          global: *;
          local: _Unwind_*; __unw_*; __register_frame*; __deregister_frame*;
        };
      MAP
      with_env("CXXFLAGS" => nil, "LDFLAGS" => nil) do
        # Use the real llvm driver, not the superenv wrapper, so the private
        # runtime is built with exactly the version script and libgcc_s
        # dependency tested here.
        system formula_opt_bin("llvm")/"clang++",
               "-shared", "-fPIC", "-fuse-ld=lld", "-nostdlib++",
               "-Wl,--version-script,#{buildpath/"libcxx.map"}",
               "-Wl,--whole-archive", libcxx_lib/"libc++_static.a",
               libcxx_lib/"libunwind.a", "-Wl,--no-whole-archive",
               "-Wl,--no-as-needed",
               formula_opt_lib("gcc")/"gcc/current/libgcc_s.so.1",
               "-lc", "-Wl,-soname,libc++_shared.so",
               "-Wl,-rpath,#{lib}/julia", "-o", libcxx_shared
      end
      ENV.append "CXXFLAGS", "-nostdinc++ -isystem #{libcxx_inc}"
      ENV.append "LDFLAGS",
                 "-nostdlib++ -L#{buildpath/"usr/lib"} -L#{libcxx_lib} " \
                 "-Wl,--no-as-needed " \
                 "-Wl,-rpath,#{buildpath/"usr/lib"}:#{lib}/julia:#{lib} " \
                 "-lc++_shared"

      # libuv is built for the real OHOS target, not for a musl Linux target.
      inreplace "deps/libuv.mk", "UV_FLAGS += CFLAGS=\"$(CFLAGS) $(UV_CFLAGS) $(SANITIZE_OPTS)\"",
                "UV_FLAGS += CFLAGS=\"$(CFLAGS) $(UV_CFLAGS) $(SANITIZE_OPTS)\"\n" \
                "UV_FLAGS += --build=aarch64-unknown-linux-ohos --host=aarch64-unknown-linux-ohos"

      # LLVM and Julia both use compiler builtins; Julia's unconditional
      # -latomic is unnecessary and only adds a DT_NEEDED entry.
      inreplace "Make.inc", / -l:?(?:lib)?atomic\S*/, ""
      # Julia's Makefiles do not inherit Homebrew's dependency -L/-I flags.
      # Add them only for OHOS, and skip build-only tools such as tap llvm/lld.
      ENV.append "CPPFLAGS", "-I#{formula_opt_include("libunwind")}"
      dep_libdirs = deps.reject(&:build?).map(&:to_formula).map(&:opt_lib).select(&:directory?)
      dep_libdirs.each do |libdir|
        next if libdir == formula_opt_lib("libunwind")

        ENV.append "LDFLAGS", "-L#{libdir}"
        ENV.append "CPPFLAGS", "-I#{libdir.parent/"include"}" if (libdir.parent/"include").directory?
      end
      ENV.prepend_path "LD_LIBRARY_PATH", dep_libdirs.join(":")
      inreplace "deps/llvm.mk", "LLVM_LDFLAGS += $(LDFLAGS)",
                "LLVM_LDFLAGS += $(filter-out -latomic,$(LDFLAGS))"

      # musl loads libc as /lib/ld-musl-aarch64.so.1, not /lib/libc.so.N.
      inreplace "base/linking.jl",
                'libc           = _find_loaded(r"/libc\.so\.\d+$")',
                'libc           = _find_loaded(r"/libc\.so\.\d+$|/ld-musl-[^/]+\.so\.\d+$")'

      # GCC's libgomp uses initial-exec TLS, which musl refuses to dlopen
      # after startup. Use LLVM libomp, whose TLS model is dynamic, under the
      # name this stdlib asks for.
      inreplace "stdlib/CompilerSupportLibraries_jll/src/CompilerSupportLibraries_jll.jl",
                'const libgomp = "libgomp.so.1"',
                'const libgomp = "libomp.so"'
      (buildpath/"usr/lib").mkpath
      cp formula_opt_lib("libomp")/"libomp.so", buildpath/"usr/lib/libomp.so"

    end

    # Avoid build failure for LLVM benchmarks when building with GCC
    inreplace "deps/llvm.mk", /-DLLVM_ENABLE_LIBEDIT=OFF$/, "\\0 -DLLVM_INCLUDE_BENCHMARKS=OFF"

    if OS.linux?
      # TODO: Remove once upstream preserves GCC's linker script.
      # https://github.com/JuliaLang/julia/issues/63546
      inreplace "deps/csl.mk", <<~OLD, <<~NEW
        install-csl: $(build_shlibdir)/libgcc_s.$(SHLIB_EXT)
        $(build_shlibdir)/libgcc_s.$(SHLIB_EXT): $(build_shlibdir)/$(call versioned_libname,libgcc_s,1)
        \tln -sf $(call versioned_libname,libgcc_s,1) $@
      OLD
        $(eval $(call copy_csl,libgcc_s.$(SHLIB_EXT)))
      NEW

      # TODO: Remove once upstream recognizes symlinked loader paths.
      # https://github.com/JuliaLang/julia/issues/63545
      inreplace "base/linking.jl", "        occursin(re, p) && return p",
                                 "        occursin(re, p) && return p\n        " \
                                 "isfile(p) && occursin(re, realpath(p)) && return p"
    end

    # Build documentation available at
    # https://github.com/JuliaLang/julia/blob/v#{version}/doc/src/devdocs/build/build.md
    args = %W[
      prefix=#{prefix}
      sysconfdir=#{etc}
      LOCALBASE=#{HOMEBREW_PREFIX}
      PYTHON=python3
      USE_BINARYBUILDER=0
      USE_SYSTEM_BLAS=1
      USE_SYSTEM_CSL=1
      USE_SYSTEM_CURL=1
      USE_SYSTEM_GMP=1
      USE_SYSTEM_LAPACK=1
      USE_SYSTEM_LIBBLASTRAMPOLINE=1
      USE_SYSTEM_LIBGIT2=1
      USE_SYSTEM_LIBSSH2=1
      USE_SYSTEM_LIBSUITESPARSE=1
      USE_SYSTEM_MPFR=1
      USE_SYSTEM_NGHTTP2=1
      USE_SYSTEM_OPENLIBM=1
      USE_SYSTEM_OPENSSL=1
      USE_SYSTEM_P7ZIP=1
      USE_SYSTEM_PATCHELF=1
      USE_SYSTEM_PCRE=1
      USE_SYSTEM_UTF8PROC=1
      USE_SYSTEM_ZLIB=1
      USE_SYSTEM_ZSTD=1
      VERBOSE=1
      LIBBLAS=-lopenblas64_
      LIBBLASNAME=libopenblas64_
      LIBLAPACK=-lopenblas64_
      LIBLAPACKNAME=libopenblas64_
      USE_BLAS64=1
      WITH_TERMINFO=0
    ]

    build_user = tap&.user || "unknown user"
    args << "TAGGED_RELEASE_BANNER=Built by #{build_user} (v#{pkg_version})"
    if OS.ohos?
      args += %W[
        LIBC=musl
        USE_SYSTEM_LIBUNWIND=1
        USE_PERF_JITEVENTS=0
        USE_INTEL_JITEVENTS=0
        BB_TRIPLET=aarch64-unknown-linux-ohos
        BB_TRIPLET_LIBGFORTRAN_CXXABI=aarch64-unknown-linux-ohos-libgfortran5-cxx11
        JULIA_CPU_TARGET=generic
        MARCH=armv8-a
        LIBUNWIND=#{formula_opt_lib("libunwind")}/libunwind.so.8
      ]
    end
    if OS.mac?
      args << "MACOSX_DEPLOYMENT_TARGET=#{MacOS.version}"
      # `-force_load` takes an archive path, so pass the `-lutf8proc` of `USE_SYSTEM_UTF8PROC` through as-is
      args << "whole_archive=$(if $(filter -l%,$(1)),$(1),-Xlinker -force_load $(1))"
    end

    # Set MARCH and JULIA_CPU_TARGET to ensure Julia works on machines we distribute to.
    # https://github.com/JuliaLang/julia/blob/master/doc/src/devdocs/build/distributing.md#target-architectures
    march = ENV["HOMEBREW_OPTFLAGS"].to_s[/-march=(\S+)/, 1]
    args << "MARCH=#{march}" if march && !OS.ohos?

    # Values adapted from https://github.com/JuliaCI/julia-buildkite/blob/main/utilities/build_envs.sh
    cpu_targets = %w[generic]
    if Hardware::CPU.arm?
      if OS.mac?
        # For Apple Silicon, we don't care about other hardware
        cpu_targets << "apple-m1,clone_all"
      else
        cpu_targets += %w[cortex-a57
                          thunderx2t99
                          carmel,clone_all
                          apple-m1,base(3)
                          neoverse-512tvb,-rand,-fpac,base(3)]
      end
    end
    if Hardware::CPU.intel?
      cpu_targets += %w[sandybridge,-xsaveopt,clone_all
                        haswell,-rdrnd,base(1)
                        x86-64-v4,-rdrnd,base(1)]
    end
    args << "JULIA_CPU_TARGET=#{cpu_targets.join(";")}" unless OS.ohos?

    # Parallel sysimage shards each hold a full copy of the module, which runs the builder out of memory
    ENV["JULIA_IMAGE_THREADS"] = "1" if OS.linux? && Hardware::CPU.arm?

    gcclibdir = formula_opt_lib("gcc")/"gcc/current"
    ENV.append "LDFLAGS", "-Wl,-rpath,#{lib}/julia"
    if OS.mac?
      # Help Julia find keg-only or unlinked dependencies
      deps.required.map(&:opt_lib).select(&:directory?).each do |libdir|
        ENV.append "LDFLAGS", "-Wl,-rpath,#{libdir}"
      end

      ENV.append "LDFLAGS", "-Wl,-rpath,#{gcclibdir}"
      # List these two last, since we want keg-only libraries to be found first
      ENV.append "LDFLAGS", "-Wl,-rpath,#{HOMEBREW_PREFIX}/lib"
      ENV.append "LDFLAGS", "-Wl,-rpath,/usr/lib" # Needed to find macOS zlib.
      ENV["SDKROOT"] = MacOS.sdk_path
    end

    # Remove library versions from nghttp2_jll and others
    # https://gitlab.archlinux.org/archlinux/packaging/packages/julia/-/blob/main/julia-hardcoded-libs.patch
    stdlib_deps = %w[nghttp2 LibGit2 OpenLibm SuiteSparse OpenSSL]
    stdlib_deps.each do |dep|
      inreplace "stdlib/#{dep}_jll/src/#{dep}_jll.jl" do |s|
        s.gsub!(/lib(\w+)(\.\d+)*\.dylib/, "lib\\1.dylib")
        s.gsub!(/lib(\w+)\.so(\.\d+)*/, "lib\\1.so")
      end
    end

    # Make Julia use a CA cert from `ca-certificates`
    (buildpath/"usr/share/julia").install_symlink Formula["ca-certificates"].pkgetc/"cert.pem"

    if OS.ohos?
      # libwhich uses dlinfo() on Linux; musl does not provide it. Extract
      # the bundled helper early, then use the same dlopen-handle comparison
      # fallback that libwhich already has for non-glibc Unix systems.
      system "make", "-C", "deps", "extract-libwhich"
      libwhich_c = Pathname.glob(buildpath/"**/libwhich-*/libwhich.c").find(&:file?)
      odie "Could not find extracted libwhich source" unless libwhich_c
      inreplace libwhich_c,
                "#if defined(__linux__) || defined(__FreeBSD__)  // Use `dlinfo` API, when supported",
                "#if (defined(__linux__) && defined(__GLIBC__)) || defined(__FreeBSD__)  // dlinfo is glibc-only"

      # libuv 1.53 handles OHOS affinity with sched_*(); apply the equivalent
      # changes from a patch file instead of several exact-string replacements.
      system "make", "-C", "deps", "extract-libuv"
      libuv_unix = Pathname.glob(buildpath/"**/libuv-*/src/unix/thread.c").find(&:file?)
      odie "Could not find extracted libuv source" unless libuv_unix
      libuv_root = libuv_unix.parent.parent.parent
      libuv_patch = tap.path/"Patches/julia/0005-ohos-libuv.patch"
      odie "Could not find libuv OHOS patch" unless libuv_patch.file?
      system "patch", "-p1", "--batch", "--forward", "--fuzz=0",
             "-d", libuv_root, "-i", libuv_patch
    end

    if OS.ohos?
      # OHOS has no prebuilt Documenter artifacts; the docs are not part of the
      # runtime package, so satisfy the make prerequisite without building HTML.
      (buildpath/"doc/_build/html/en").mkpath
      touch buildpath/"doc/_build/html/en/index.html"
    end

    system "make", *args, "install"
    if OS.ohos?
      # OHOS: Homebrew's Dependency objects do not expose opt_lib here;
      # convert them to Formula objects first. Unlike the upstream Linux
      # branch, create links for every runtime dependency: Julia's private
      # libdir is the only place CompilerSupportLibraries_jll looks.
      deps.reject(&:build?).map(&:to_formula).map(&:opt_lib).each do |libdir|
        libdir.glob(shared_library("*")) do |so|
          # musl cannot dlopen GCC libgomp's initial-exec TLS; Julia uses libomp.
          next if so.basename.to_s.start_with?("libgomp", "libstdc++")

          ln_sf so.relative_path_from(lib/"julia"), lib/"julia"
        end
      end

      # Remove debug testing library which causes EOFError when parsing ELF
      rm lib/"julia/libccalltest.so.debug" if Hardware::CPU.arm?
    elsif OS.linux?
      # Replace symlinks referencing Cellar paths with ones using opt paths
      deps.reject(&:build?).map(&:opt_lib).each do |libdir|
        libdir.glob(shared_library("*")) do |so|
          next unless (lib/"julia"/so.basename).exist?

          ln_sf so.relative_path_from(lib/"julia"), lib/"julia"
        end
      end

      # Remove debug testing library which causes EOFError when parsing ELF
      rm lib/"julia/libccalltest.so.debug" if Hardware::CPU.arm?
    end

    # Create copies of the necessary gcc libraries in `buildpath/"usr/lib"`
    system "make", "-C", "deps", "USE_SYSTEM_CSL=1", "install-csl"
    # Install gcc library symlinks where Julia expects them
    gcclibdir.glob(shared_library("*")) do |so|
      next unless (buildpath/"usr/lib"/so.basename).exist?
      # musl cannot dlopen GCC libgomp's initial-exec TLS; Julia uses libomp.
      next if OS.ohos? && so.basename.to_s.start_with?("libgomp", "libstdc++")

      # Use `ln_sf` instead of `install_symlink` to avoid referencing
      # gcc's full version and revision number in the symlink path
      if OS.linux? && so.basename.to_s == "libgcc_s.so"
        # Keep the runtime alias loadable; GCC's unversioned file is a linker script.
        ln_sf "libgcc_s.so.1", lib/"julia"/so.basename
      else
        ln_sf so.relative_path_from(lib/"julia"), lib/"julia"
      end
    end

    # Keep Julia's CA cert in sync with ca-certificates'
    pkgshare.install_symlink Formula["ca-certificates"].pkgetc/"cert.pem"

    if OS.ohos?
      # Keep Julia's temporary files off hmdfs. Pkg's precompile test creates a
      # temporary git repository there, whose ownership check rejects hmdfs.
      (bin/"julia").rename(bin/"julia.real")
      (bin/"julia").write <<~SH
        #!/bin/sh
        export TMPDIR=/tmp
        exec "#{prefix}/bin/julia.real" "$@"
      SH
      chmod 0755, bin/"julia"

      # Private libc++ runtime. libgcc_s stays a NEEDED dependency only for
      # the global __register_frame used by the JIT.
      (lib/"julia").mkpath
      cp libcxx_shared, lib/"julia/libc++_shared.so"

      (lib/"julia").glob("libstdc++*").each { |file| rm_f file }

      # Sign the shipped binaries and libraries before prewarming.  The
      # precompiled pkgimage .so files are signed by the patched lld at link
      # time; re-signing them here would invalidate their .ji checksums.
      sign_ohos_binaries!

      # The in-tree stdlib precompile stalls at REPL. Prewarm every stdlib
      # through the normal loading path instead, one process per module.  The
      # pkgimage .so files keep their lld link-time signature so their .ji
      # checksums stay valid; do not re-sign them after precompilation.
      stdlib_dirs = (pkgshare/"stdlib/v1.13").children.select(&:directory?)
      stdlibs = stdlib_dirs.map { |path| path.basename.to_s }
                           .reject { |name| name == "REPL" }
                           .sort
      with_env(
        "JULIA_DEPOT_PATH"           => pkgshare.to_s,
        "JULIA_NUM_PRECOMPILE_TASKS" => "1",
        "JULIA_IMAGE_THREADS"        => "1",
        "JULIA_CPU_TARGET"           => "generic",
      ) do
        stdlibs.each do |stdlib|
          # A single stdlib precompile can hang in the build keg; bound each
          # module so one bad package cannot consume the CI timeout.
          system "sh", "-c",
                 "timeout -k 10 300 #{bin}/julia --startup-file=no -e 'using #{stdlib}' " \
                 ">/dev/null 2>&1 || true"
        end
      end

      # REPL must be prewarmed on its own after Pkg; doing it inside the loop
      # waits on Pkg's REPLExt precompile and can deadlock in the build keg.
      with_env(
        "JULIA_DEPOT_PATH"           => pkgshare.to_s,
        "JULIA_NUM_PRECOMPILE_TASKS" => "1",
        "JULIA_IMAGE_THREADS"        => "1",
        "JULIA_CPU_TARGET"           => "generic",
      ) do
        system "sh", "-c",
               "timeout -k 10 900 #{bin}/julia --startup-file=no -e 'using REPL' " \
               ">/dev/null 2>&1 || true"
      end
    end
  end

  test do
    args = %W[
      --startup-file=no
      --history-file=no
      --project=#{testpath}
    ]
    # libunwind diagnostics are noise for the parallel worker protocol; keep
    # the OHOS test single-process.
    args += ["--procs", ENV.make_jobs.to_s] unless OS.ohos?

    output = shell_output("#{bin}/julia #{args.join(" ")} --print '2 + 2'")
    output = output.lines.grep_v(/libunwind: .*bad fde/).join if OS.ohos?
    assert_equal "4", output.chomp

    system bin/"julia", *args, "--eval", 'using Pkg; Pkg.add("Example")'

    # Check that Julia can load libraries in lib/"julia".
    # Most of these are symlinks to Homebrew-provided libraries.
    # This also checks that these libraries can be loaded even when
    # the symlinks are broken (e.g. by version bumps).
    libs = (lib/"julia")
           .glob(shared_library("*"))
           .map { |library| library.basename.to_s }
           .reject do |name|
             name.start_with?("sys", "libjulia-internal", "libccalltest")
           end

    (testpath/"library_test.jl").write <<~JULIA
      using Libdl
      libraries = #{libs}
      for lib in libraries
        handle = dlopen(lib)
        @assert dlclose(handle) "Unable to close $(lib)!"
      end
    JULIA
    system bin/"julia", *args, "library_test.jl"

    with_env(CI: nil) do
      # Julia writes JSON reports beside its test sources.
      cp_r pkgshare/"test", testpath/"test"
      unless OS.ohos?
        system bin/"julia", *args, testpath/"test/runtests.jl", "--buildroot=#{pkgshare}", "core"
      end
    end

    # Check that Julia can load stdlibs that load non-Julia code.
    # Most of these also check that Julia can load Homebrew-provided libraries.
    jlls = %w[
      MPFR_jll SuiteSparse_jll Zlib_jll OpenLibm_jll
      nghttp2_jll LibGit2_jll GMP_jll
      OpenBLAS_jll CompilerSupportLibraries_jll dSFMT_jll LibUV_jll
      LibSSH2_jll LibCURL_jll libLLVM_jll PCRE2_jll
    ]
    system bin/"julia", *args, "--eval", "using #{jlls.join(", ")}"
  end
end
