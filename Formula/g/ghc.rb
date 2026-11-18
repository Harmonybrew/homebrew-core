class Ghc < Formula
  desc "Glorious Glasgow Haskell Compilation System"
  homepage "https://haskell.org/ghc/"
  url "https://downloads.haskell.org/~ghc/9.14.1/ghc-9.14.1-src.tar.xz"
  sha256 "2a83779c9af86554a3289f2787a38d6aa83d00d136aa9f920361dd693c101e77"
  license "BSD-3-Clause"
  revision 3
  head "https://gitlab.haskell.org/ghc/ghc.git", branch: "master"

  livecheck do
    url "https://www.haskell.org/ghc/"
    regex(/href=.*?download[_-]ghc[_-]v?(\d+(?:[._]\d+)+)\.html/i)
    strategy :page_match do |page, regex|
      page.scan(regex).map { |match| match[0].tr("_", ".") }
    end
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4384edc1fd1995e0e2e844e8b0fd5829a2b3b03ca1d5154141cbdec092a67777"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "ohos-sdk-native" => :build if OS.ohos?
  depends_on "python@3.15" => :build
  depends_on "sphinx-doc" => :build
  depends_on "xz" => :build
  depends_on "gmp"

  uses_from_macos "m4" => :build
  uses_from_macos "libffi"
  uses_from_macos "ncurses"

  on_linux do
    on_arm do
      # Work around build failure with Ubuntu 22.04 toolchain (gcc/ld):
      #
      # _build/stage1/compiler/build/GHC.p_dyn_o:(.text..LsO3B_info+0x198): relocation truncated to fit:
      # R_AARCH64_JUMP26 against symbol `ghczm9zi12zi2zminplace_GHCziUtilsziPanic_showGhcException_info'
      # defined in .text.ghczm9zi12zi2zminplace_GHCziUtilsziPanic_showGhcException_info section in
      # _build/stage1/compiler/build/GHC/Utils/Panic.p_dyn_o
      depends_on "binutils" => :build
    end
  end

  # A binary of ghc is needed to bootstrap ghc
  # NOTE: GHC 9.12.3 fails https://gitlab.haskell.org/ghc/ghc/-/issues/26715
  resource "binary" do
    on_macos do
      on_arm do
        url "https://downloads.haskell.org/~ghc/9.12.2/ghc-9.12.2-aarch64-apple-darwin.tar.xz"
        sha256 "4b61b933028c63ace950236ea3382d02e51a3d9cbd1ca3f6cf4fe14c71ff436c"
      end
      on_intel do
        url "https://downloads.haskell.org/~ghc/9.12.2/ghc-9.12.2-x86_64-apple-darwin.tar.xz"
        sha256 "e7a40e39059dd3619d7884b7382f357e79a0f4e430181b805bdd57b3be9a7300"
      end
    end
    on_linux do
      on_arm do
        url "https://downloads.haskell.org/~ghc/9.12.2/ghc-9.12.2-aarch64-deb10-linux.tar.xz"
        sha256 "6048eae62ede069459398fa6f2e92ab9719e1b83e93a9014e6a410c54ed2755f"
      end
      on_intel do
        url "https://downloads.haskell.org/~ghc/9.12.2/ghc-9.12.2-x86_64-ubuntu20_04-linux.tar.xz"
        sha256 "0cffff0a74131465bb5d1447400ea46080a10e3cd46d6c9559aa6f2a6a7537ac"
      end
    end
  end

  if OS.ohos?
    # OHOS is musl-based, so the upstream glibc bootstrap cannot run on the
    # host. Build the OHOS-targeting bootstrap compiler in a build-local
    # Ubuntu chroot instead of downloading a GHC compiled by another project.
    resource "ohos-bootstrap-source" do
      url "https://downloads.haskell.org/~ghc/9.12.2/ghc-9.12.2-src.tar.xz"
      sha256 "0e49cd5dde43f348c5716e5de9a5d7a0f8d68d945dc41cf75dfdefe65084f933"
    end

    resource "ohos-bootstrap-ghc" do
      url "https://downloads.haskell.org/~ghc/9.10.1/ghc-9.10.1-aarch64-deb10-linux.tar.xz"
      sha256 "e6df50e62b696e3a8b759670fc79207ccc26e88a79a047561ca1ccb8846157dd"
    end

    resource "ubuntu-base" do
      url "https://cdimage.ubuntu.com/ubuntu-base/releases/24.04/release/ubuntu-base-24.04.5-base-arm64.tar.gz"
      sha256 "a91d5a93010193712d346d761372b7c9db6dfcf093893161c64ca107f05914f2"
    end
  end

  resource "cabal-install" do
    on_macos do
      on_arm do
        url "https://downloads.haskell.org/~cabal/cabal-install-3.16.1.0/cabal-install-3.16.1.0-aarch64-darwin.tar.xz"
        sha256 "e02f4561fbce72b198a3c6c81b9f211f9c7cbf40c073f8f2ee59f835dd1dd502"
      end
      on_intel do
        url "https://downloads.haskell.org/~cabal/cabal-install-3.16.1.0/cabal-install-3.16.1.0-x86_64-darwin.tar.xz"
        sha256 "e09fec9aa6379d79a749d337446fa72f03f880a577d149c7b039592860bea095"
      end
    end
    on_linux do
      on_arm do
        if OS.ohos?
          # OpenHarmony is musl-based; use the Alpine (musl) cabal binary.
          url "https://downloads.haskell.org/~cabal/cabal-install-3.16.1.0/cabal-install-3.16.1.0-aarch64-linux-alpine3_22.tar.xz"
          sha256 "9a49d42a0d4962c960feab3ec2bcf6956bcc4ef04699237e4c0ab50037341f68"
        else
          url "https://downloads.haskell.org/~cabal/cabal-install-3.16.1.0/cabal-install-3.16.1.0-aarch64-linux-deb10.tar.xz"
          sha256 "88363ac9f40849adf050872c14c0891eafcba5482f73537c9f2892943d135aa7"
        end
      end
      on_intel do
        url "https://downloads.haskell.org/~cabal/cabal-install-3.16.1.0/cabal-install-3.16.1.0-x86_64-linux-ubuntu20_04.tar.xz"
        sha256 "4396b9beb4e77e9a732aea35c3f12fa0993a64ea32d257add4b7b7d5b23c7894"
      end
    end
  end

  if OS.ohos?
    # The OHOS port needs config.guess/config.sub to recognise the `ohos`
    # libc/kernel triple; this patch is Harmonybrew-only.
    patch do
      file "Patches/ghc/ghc-9.14.1-ohos.patch"
    end
  end

  def install
    # ENV.cc and ENV.cxx return specific compiler versions on Ubuntu, e.g.
    # gcc-11 and g++-11 on Ubuntu 22.04. Using such values effectively causes
    # the bottle (binary package) to only run on systems where gcc-11 and g++-11
    # binaries are available. This breaks on many systems including Arch Linux,
    # Fedora and Ubuntu 24.04, as they provide g** but not g**-11 specifically.
    #
    # The workaround here is to hard-code both CC and CXX on Linux.
    ENV["CC"] = ENV["ac_cv_path_CC"] = OS.linux? ? "cc" : ENV.cc
    ENV["CXX"] = ENV["ac_cv_path_CXX"] = OS.linux? ? "c++" : ENV.cxx
    ENV["LD"] = ENV["MergeObjsCmd"] = "ld"
    ENV["PYTHON"] = python3

    binary = OS.ohos? ? install_ohos_bootstrap : buildpath/"binary"
    args = %W[
      --with-gmp-includes=#{formula_opt_include("gmp")}
      --with-gmp-libraries=#{formula_opt_lib("gmp")}
    ]
    unless OS.ohos?
      resource("binary").stage do
        system "./configure", "--prefix=#{binary}", *args
        ENV.deparallelize { system "make", "install" }
      end
      ENV.prepend_path "PATH", binary/"bin"
    end

    resource("cabal-install").stage { (binary/"bin").install "cabal" }
    system "cabal", "v2-update"
    if build.head?
      system "cabal", "v2-install", "alex", "happy", *std_cabal_v2_args(installdir: binary/"bin")
      system "./boot"
    end

    if OS.mac?
      # https://gitlab.haskell.org/ghc/ghc/-/issues/22595#note_468423
      args << "--with-ffi-libraries=#{MacOS.sdk_path}/usr/lib"
      args << "--with-ffi-includes=#{MacOS.sdk_path}/usr/include/ffi"
    elsif OS.ohos?
      # OpenHarmony links GHC against the Homebrew-provided libffi and
      # ncurses. The latter is required by the in-tree terminfo package.
      args << "--with-ffi-libraries=#{formula_opt_lib("libffi")}"
      args << "--with-ffi-includes=#{formula_opt_include("libffi")}"
      args << "--with-curses-libraries=#{formula_opt_lib("ncurses")}"
      args << "--with-curses-includes=#{formula_opt_include("ncurses")}"
    end

    if OS.ohos?
      # The OHOS source tree needs `configure` regenerated after the
      # config.guess/config.sub patch is applied.
      system "python3", "boot.source"
      chmod 0755, "configure"
    end

    system "./configure", "--prefix=#{prefix}", "--disable-numa", "--with-system-libffi", *args
    hadrian_args = %W[
      -j#{ENV.make_jobs}
      --prefix=#{prefix}
      --flavour=release
      --docs=no-haddocks
      --docs=no-sphinx-html
      --docs=no-sphinx-pdfs
    ]
    # Libraries dynamically loaded by the GHC runtime need RTS symbols in the global namespace.
    hadrian_args << "*.rts.ghc.link.opts += -optl-Wl,-z,global" if OS.ohos?
    # Build PIC so static libraries can be used to build PIE in dependents. This is the default on ARM:
    # https://gitlab.haskell.org/ghc/ghc/-/blob/ghc-9.14.1-release/compiler/GHC/Driver/DynFlags.hs#L1275-1300
    hadrian_args << "*.*.ghc.*.opts += -fPIC -fexternal-dynamic-refs" if OS.linux? && !Hardware::CPU.arm?

    # Let hadrian handle its own parallelization
    ENV.deparallelize { system "hadrian/build", "install", *hadrian_args }

    bash_completion.install "utils/completion/ghc.bash" => "ghc"
    ghc_libdir = build.head? ? lib.glob("ghc-*").first : lib/"ghc-#{version}"
    (ghc_libdir/"lib/package.conf.d/package.cache").unlink
    (ghc_libdir/"lib/package.conf.d/package.cache.lock").unlink

    if OS.ohos?
      # Ensure programs produced by the installed compiler can find the
      # shared libraries used by the target RTS and core packages.
      runtime_rpaths = %w[gmp libffi ncurses].map do |dependency|
        "-Wl,-rpath,#{formula_opt_lib(dependency)}"
      end.join(" ")
      inreplace ghc_libdir/"lib/settings",
                "-Wl,--no-as-needed",
                "#{runtime_rpaths} -Wl,--no-as-needed"
    end
  end

  def install_ohos_bootstrap
    chroot_dir = buildpath/"ohos-bootstrap-chroot"
    chroot_dir.mkpath

    resource("ubuntu-base").stage do
      cp_r Pathname.pwd.children, chroot_dir, dereference_root: false
    end

    # Ubuntu base does not ship device nodes. They are needed by apt and the
    # bootstrap GHC, and this mirrors the build-local chroot setup used by glibc.
    dev_dir = chroot_dir/"dev"
    dev_dir.mkpath
    {
      "null"    => [1, 3],
      "zero"    => [1, 5],
      "full"    => [1, 7],
      "random"  => [1, 8],
      "urandom" => [1, 9],
    }.each do |name, (major, minor)|
      system "mknod", "-m", "666", (dev_dir/name).to_s, "c", major.to_s, minor.to_s
    end

    resolv_conf = chroot_dir/"etc/resolv.conf"
    rm resolv_conf if resolv_conf.exist? || resolv_conf.symlink?
    resolv_conf.write(File.exist?("/etc/resolv.conf") ? File.read("/etc/resolv.conf") : "nameserver 8.8.8.8\n")
    chmod 01777, chroot_dir/"tmp"

    source_dir = buildpath/"ohos-bootstrap-source"
    resource("ohos-bootstrap-source").stage do
      source_dir.install Dir["*"]
    end
    system "patch", "--batch", "-d", source_dir, "-p1", "-i",
           tap.path/"Patches/ghc/ghc-9.12.2-bootstrap.patch"

    chroot_build = chroot_dir/"build"
    chroot_build.mkpath
    cp_r source_dir.children, chroot_build

    resource("ohos-bootstrap-ghc").stage do
      (chroot_dir/"bootstrap-ghc").install Dir["*"]
    end
    ghc = chroot_dir/"bootstrap-ghc/bin/ghc-9.10.1"
    mv ghc, Pathname.new("#{ghc}.real")
    ghc.write <<~SH
      #!/bin/bash
      exec /bootstrap-ghc/bin/ghc-9.10.1.real -B/bootstrap-ghc/lib "$@"
    SH
    chmod 0755, ghc

    ghc_pkg = chroot_dir/"bootstrap-ghc/bin/ghc-pkg-9.10.1"
    mv ghc_pkg, Pathname.new("#{ghc_pkg}.real")
    ghc_pkg.write <<~SH
      #!/bin/bash
      exec /bootstrap-ghc/bin/ghc-pkg-9.10.1.real \
        --global-package-db=/bootstrap-ghc/lib/package.conf.d \
        --no-user-package-db "$@"
    SH
    chmod 0755, ghc_pkg

    hsc2hs = chroot_dir/"bootstrap-ghc/bin/hsc2hs-ghc-9.10.1"
    mv hsc2hs, Pathname.new("#{hsc2hs}.real")
    hsc2hs.write <<~SH
      #!/bin/bash
      exec /bootstrap-ghc/bin/hsc2hs-ghc-9.10.1.real \
        --template=/bootstrap-ghc/lib/template-hsc.h "$@"
    SH
    chmod 0755, hsc2hs

    ohos_sdk = formula_opt_prefix("ohos-sdk-native")
    chroot_sdk = chroot_dir/"ohos-sdk"
    chroot_sdk.mkpath
    %w[llvm sysroot build build-tools].each do |component|
      cp_r ohos_sdk/component, chroot_sdk if (ohos_sdk/component).exist?
    end

    # The SDK compiler is a musl executable. Keep it runnable alongside the
    # glibc Ubuntu userland. The SDK's lld needs its bundled libraries, which
    # cannot be resolved through $ORIGIN in a chroot without /proc.
    chroot_lib = chroot_dir/"lib"
    chroot_lib.mkpath
    cp Pathname.new("/lib/ld-musl-aarch64.so.1"), chroot_lib/"ld-musl-aarch64.so.1"
    ln_s "ld-musl-aarch64.so.1", chroot_lib/"libc.so"
    sdk_llvm_bin = chroot_sdk/"llvm/bin"
    rm sdk_llvm_bin/"ld.lld"
    (sdk_llvm_bin/"ld.lld").write <<~SH
      #!/bin/bash
      export LD_LIBRARY_PATH=/ohos-sdk/llvm/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
      exec -a "$0" /ohos-sdk/llvm/bin/lld "$@"
    SH
    chmod 0755, sdk_llvm_bin/"ld.lld"

    deps_dir = chroot_dir/"deps"
    (deps_dir/"gmp").mkpath
    (deps_dir/"libffi").mkpath
    cp_r formula_opt_prefix("gmp").children, deps_dir/"gmp"
    cp_r formula_opt_prefix("libffi").children, deps_dir/"libffi"

    build_script = chroot_dir/"build-ohos-bootstrap.sh"
    build_script.write <<~SH
      set -eu
      export HOME=/root
      export LANG=C.UTF-8
      export LC_ALL=C.UTF-8
      export DEBIAN_FRONTEND=noninteractive
      export PATH=/bootstrap-ghc/bin:/ohos-sdk/llvm/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

      # The chroot has no /proc, so glibc cannot expand the bootstrap GHC's
      # $ORIGIN-relative RUNPATH. Point it at its bundled package libraries.
      export LD_LIBRARY_PATH=/bootstrap-ghc/lib/aarch64-linux-ghc-9.10.1

      apt-get update
      apt-get install -y --no-install-recommends \
        autoconf \
        automake \
        binutils-gold \
        build-essential \
        ca-certificates \
        curl \
        libffi-dev \
        libgmp-dev \
        libtinfo6 \
        libtool \
        python3 \
        tar \
        xz-utils

      sdk_bin=/ohos-sdk/llvm/bin
      export CC="$sdk_bin/aarch64-unknown-linux-ohos-clang"
      export CXX="$sdk_bin/aarch64-unknown-linux-ohos-clang++"
      export CPP="$CC -E"
      export LD="$sdk_bin/ld.lld"
      export AR="$sdk_bin/llvm-ar"
      export AS="$sdk_bin/llvm-as"
      export NM="$sdk_bin/llvm-nm"
      export RANLIB="$sdk_bin/llvm-ranlib"
      export STRIP="$sdk_bin/llvm-strip"
      export OBJCOPY="$sdk_bin/llvm-objcopy"
      export OBJDUMP="$sdk_bin/llvm-objdump"

      cd /build
      if grep -q '^FP_CC_SUPPORTS_TARGET' configure.ac; then
        echo "OHOS bootstrap configure.ac was not patched" >&2
        exit 1
      fi
      python3 boot.source
      if grep -q 'supports --target' configure; then
        echo "OHOS bootstrap configure still probes --target" >&2
        exit 1
      fi
      chmod 0755 configure

      CrossCompiling=YES \
      GHC=/bootstrap-ghc/bin/ghc \
      ./configure \
        --target=aarch64-unknown-linux-ohos \
        --disable-numa \
        --with-gmp-includes=/deps/gmp/include \
        --with-gmp-libraries=/deps/gmp/lib \
        --with-system-libffi \
        --with-ffi-includes=/deps/libffi/include \
        --with-ffi-libraries=/deps/libffi/lib

      python3 hadrian/bootstrap/bootstrap.py \
        -w /bootstrap-ghc/bin/ghc \
        -d hadrian/bootstrap/plan-bootstrap-9_10_1.json

      hadrian_bin=_build/bin/hadrian
      if [ ! -x "$hadrian_bin" ]; then
        hadrian_bin="$(find _build -type f -name hadrian -perm -111 | head -n 1)"
      fi
      test -x "$hadrian_bin"

      # The first pass builds Stage0 with the bootstrap compiler. It stops
      # when Stage1 switches to the in-tree compiler, because the chroot has no
      # /proc/self/exe for the compiler to discover its top directory. Resume
      # the same target with an explicit top directory.
      set +e
      "$hadrian_bin" \
        -j#{ENV.make_jobs} \
        --flavour=quick \
        stage3:exe:ghc-bin \
        stage3:exe:ghc-pkg \
        stage3:exe:hsc2hs \
        stage3:exe:hp2ps \
        stage3:exe:unlit
      first_status=$?
      set -e
      stage0_ghc=_build/stage0/bin/aarch64-unknown-linux-ohos-ghc
      if [ ! -x "$stage0_ghc" ]; then
        if [ -f _build/stage0/libraries/time/build/config.log ]; then
          tail -80 _build/stage0/libraries/time/build/config.log
        fi
        exit "$first_status"
      fi

      export _GHC_TOP_DIR=/build/_build/stage0/lib
      "$hadrian_bin" \
        -j#{ENV.make_jobs} \
        --flavour=quick \
        stage3:exe:ghc-bin \
        stage3:exe:ghc-pkg \
        stage3:exe:hsc2hs \
        stage3:exe:hp2ps \
        stage3:exe:unlit
    SH
    chmod 0755, build_script

    system "chroot", chroot_dir.to_s, "/usr/bin/env", "-i",
           "HOME=/root", "LANG=C.UTF-8", "/bin/sh", "/build-ohos-bootstrap.sh"

    stage2_dir = chroot_build/"_build/stage2"
    odie "The OHOS bootstrap build did not produce stage2" unless (stage2_dir/"bin").directory?

    seed_dir = buildpath/"ohos-bootstrap"
    (seed_dir/"bin").mkpath
    (seed_dir/"lib").mkpath
    (seed_dir/"share").mkpath
    cp_r (stage2_dir/"bin").children, seed_dir/"bin"
    cp_r (stage2_dir/"lib").children, seed_dir/"lib"
    cp_r (stage2_dir/"share").children, seed_dir/"share" if (stage2_dir/"share").directory?
    (seed_dir/"version").write "9.12.2\n"

    triple = "aarch64-unknown-linux-ohos"
    Dir.glob("#{seed_dir}/bin/*").each do |file|
      next unless file.end_with?(".hi", ".o")

      rm file
    end
    Dir.glob("#{seed_dir}/bin/#{triple}-*").each do |file|
      basename = File.basename(file)
      executable = basename.delete_prefix("#{triple}-")
      ln_s basename, seed_dir/"bin/#{executable}"
    end

    settings = seed_dir/"lib/settings"
    package_confs = Pathname.glob(seed_dir/"lib/package.conf.d/*.conf")

    # Rewrite chroot-only paths after copying the seed out of the chroot.
    # GHC records the target C-- preprocessor in `settings`, so failing to
    # relocate `/ohos-sdk` makes the final build's configure step fail.
    replacements = {
      (chroot_build/"_build/stage2").to_s => seed_dir.to_s,
      "/build/_build/stage2"              => seed_dir.to_s,
      (deps_dir/"gmp").to_s               => formula_opt_prefix("gmp").to_s,
      "/deps/gmp"                         => formula_opt_prefix("gmp").to_s,
      (deps_dir/"libffi").to_s            => formula_opt_prefix("libffi").to_s,
      "/deps/libffi"                      => formula_opt_prefix("libffi").to_s,
      chroot_sdk.to_s                     => ohos_sdk.to_s,
      "/ohos-sdk"                         => ohos_sdk.to_s,
    }
    replacement_pattern = Regexp.union(replacements.keys.sort_by { |path| -path.length })
    ([settings] + package_confs).each do |file|
      inreplace(file) do |s|
        s.inreplace_string = s.inreplace_string.gsub(replacement_pattern, replacements)
      end
    end
    rm seed_dir/"lib/package.conf.d/package.cache" if (seed_dir/"lib/package.conf.d/package.cache").exist?
    rm seed_dir/"lib/package.conf.d/package.cache.lock" if (seed_dir/"lib/package.conf.d/package.cache.lock").exist?
    ENV.prepend_path "LD_LIBRARY_PATH", formula_opt_lib("gmp")
    ENV.prepend_path "LD_LIBRARY_PATH", formula_opt_lib("libffi")
    system seed_dir/"bin/#{triple}-ghc-pkg",
           "--package-db=#{seed_dir}/lib/package.conf.d", "recache"
    seed_version = Utils.safe_popen_read(seed_dir/"bin/ghc", "--numeric-version").strip
    odie "Unexpected OHOS bootstrap GHC version: #{seed_version}" if seed_version != "9.12.2"

    ENV.prepend_path "PATH", seed_dir/"bin"
    seed_dir
  end

  post_install_steps do
    run "ghc-pkg", args: ["recache"], base: :bin
  end

  test do
    (testpath/"hello.hs").write('main = putStrLn "Hello Homebrew"')
    assert_match "Hello Homebrew", shell_output("#{bin}/runghc hello.hs")
  end
end
