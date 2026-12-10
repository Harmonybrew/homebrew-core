class Emscripten < Formula
  desc "LLVM bytecode to JavaScript compiler"
  homepage "https://emscripten.org/"
  url "https://github.com/emscripten-core/emscripten/archive/refs/tags/7.0.4.tar.gz"
  sha256 "c8b454ee3a62807cdcfd074465d61e44ae04f5ae34f689da4a1466ae1215dd3e"
  license all_of: [
    "Apache-2.0", # binaryen
    "Apache-2.0" => { with: "LLVM-exception" }, # llvm
    any_of: ["MIT", "NCSA"], # emscripten
  ]
  head "https://github.com/emscripten-core/emscripten.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ad7fb85e8656d24cdc8d97806c0f20d5c6162d14064796259bbb13799de20cff"
  end

  depends_on "cmake" => :build
  # Use Homebrew's LLVM, LLD, and binaryen instead of building the bundled
  # copies: the private LLVM/binaryen builds would be linked against libc++ 23
  # while OHOS provides libc++ 15 at run time, and building LLVM is impractical
  # in the package build environment.
  depends_on "binaryen" if OS.ohos?
  depends_on "lld" if OS.ohos?
  depends_on "llvm" if OS.ohos?
  depends_on "node"
  depends_on "openjdk"
  depends_on "python@3.15"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  # Use emscripten's recommended binaryen revision to avoid build failures.
  # https://github.com/emscripten-core/emscripten/issues/12252
  # To find the correct binaryen revision, find the corresponding version commit at:
  # https://github.com/emscripten-core/emsdk/blob/main/emscripten-releases-tags.json
  # Then take this commit and go to:
  # https://chromium.googlesource.com/emscripten-releases/+/<commit>/DEPS
  # Then use the listed binaryen_revision for the revision below.
  resource "binaryen" do
    url "https://github.com/WebAssembly/binaryen/archive/f087ec2fe3a06257875c10aacdca9ee449d1d926.tar.gz"
    version "f087ec2fe3a06257875c10aacdca9ee449d1d926"
    sha256 "efe98a804e89aa25ba2d346269dd77f9fdd5aab2a6f7dd140a3e749cd7562cae"

    livecheck do
      url "https://raw.githubusercontent.com/emscripten-core/emsdk/refs/tags/#{LATEST_VERSION}/emscripten-releases-tags.json"
      regex(/["']binaryen_revision["']:\s*["'](\h+)["']/i)
      strategy :json do |json, regex|
        # TODO: Find a way to replace `json.dig("aliases", "latest")` with substituted LATEST_VERSION
        release_hash = json.dig("releases", json.dig("aliases", "latest"))
        next if release_hash.blank?

        release_url = "https://chromium.googlesource.com/emscripten-releases/+/#{release_hash}/DEPS?format=TEXT"
        match = Homebrew::Livecheck::Strategy.page_content(release_url)[:content].unpack1("m").match(regex)
        next if match.blank?

        match[1]
      end
    end
  end

  # emscripten does not support using the stable version of LLVM.
  # https://github.com/emscripten-core/emscripten/issues/11362
  # See binaryen resource above for instructions on how to update this.
  # Then use the listed llvm_project_revision for the tarball below.
  resource "llvm" do
    url "https://github.com/llvm/llvm-project/archive/79063a6c194881d4d13e04e57e91d4d2e7bc431c.tar.gz"
    version "79063a6c194881d4d13e04e57e91d4d2e7bc431c"
    sha256 "b87a4dbc5931f5c88d67f81d6a212bcf1f14067d59725a0ccb248acd2bdf8795"

    livecheck do
      url "https://raw.githubusercontent.com/emscripten-core/emsdk/refs/tags/#{LATEST_VERSION}/emscripten-releases-tags.json"
      regex(/["']llvm_project_revision["']:\s*["'](\h+)["']/i)
      strategy :json do |json, regex|
        # TODO: Find a way to replace `json.dig("aliases", "latest")` with substituted LATEST_VERSION
        release_hash = json.dig("releases", json.dig("aliases", "latest"))
        next if release_hash.blank?

        release_url = "https://chromium.googlesource.com/emscripten-releases/+/#{release_hash}/DEPS?format=TEXT"
        match = Homebrew::Livecheck::Strategy.page_content(release_url)[:content].unpack1("m").match(regex)
        next if match.blank?

        match[1]
      end
    end
  end

  if OS.ohos?
    # OHOS ships LLVM 23, which predates the wasm memory builtins used by
    # Emscripten 7, so use the portable implementations and accept LLVM 23.
    patch do
      file "Patches/emscripten/0001-ohos-llvm23-compat.patch"
    end
  end

  deny_network_access!

  def fetch
    system "npm", "ci", *std_npm_args(prefix: false)
  end

  def install
    # Avoid trying to add git hooks or test/third_party submodules which are unneeded
    ENV["CI"] = "1"
    (buildpath/"out").mkpath
    (buildpath/"out/git_submodules.stamp").write "Timestamp file created by Homebrew"

    # https://github.com/emscripten-core/emscripten/blob/main/docs/packaging.md
    system "./bootstrap.py", "--verbose"
    system "./tools/install.py", "--verbose", libexec

    # emscripten needs an llvm build with the following executables:
    # https://github.com/emscripten-core/emscripten/blob/#{version}/docs/packaging.md#dependencies
    resource("llvm").stage do
      # On OHOS, use Homebrew's LLVM and LLD below instead of building a private copy.
      next if OS.ohos?

      projects = %w[
        clang
        lld
      ]

      targets = %w[
        host
        WebAssembly
      ]

      # See upstream configuration in `src/build.py` at
      # https://chromium.googlesource.com/emscripten-releases/
      enable_terminfo = !OS.linux?
      args = %W[
        -DLLVM_ENABLE_LIBXML2=OFF
        -DLLVM_INCLUDE_EXAMPLES=OFF
        -DLLVM_LINK_LLVM_DYLIB=OFF
        -DLLVM_BUILD_LLVM_DYLIB=OFF
        -DCMAKE_BUILD_WITH_INSTALL_RPATH=ON
        -DLLVM_ENABLE_BINDINGS=OFF
        -DLLVM_TOOL_LTO_BUILD=OFF
        -DLLVM_INSTALL_TOOLCHAIN_ONLY=ON
        -DLLVM_TARGETS_TO_BUILD=#{targets.join(";")}
        -DLLVM_ENABLE_PROJECTS=#{projects.join(";")}
        -DLLVM_ENABLE_TERMINFO=#{enable_terminfo}
        -DCLANG_ENABLE_ARCMT=OFF
        -DCLANG_ENABLE_STATIC_ANALYZER=OFF
        -DLLVM_INCLUDE_TESTS=OFF
        -DLLVM_INSTALL_UTILS=OFF
        -DLLVM_ENABLE_ZSTD=OFF
        -DLLVM_ENABLE_LZMA=OFF
        -DLLVM_ENABLE_Z3_SOLVER=OFF
        -DLLVM_INCLUDE_BENCHMARKS=OFF
      ]
      args << "-DLLVM_ENABLE_LIBEDIT=OFF" if OS.linux?

      system "cmake", "-S", "llvm", "-B", "build",
                      "-G", "Unix Makefiles",
                      *args, *std_cmake_args(install_prefix: libexec/"llvm")
      system "cmake", "--build", "build"
      system "cmake", "--build", "build", "--target", "install"

      # Remove unneeded tools. Taken from upstream `src/build.py`.
      unneeded = %w[
        check cl cpp extef-mapping format func-mapping import-test offload-bundler refactor rename
      ].map { |suffix| "clang-#{suffix}" }
      unneeded += %w[lld-link ld.lld ld64.lld llvm-lib ld64.lld.darwinnew ld64.lld.darwinold]
      (libexec/"llvm/bin").glob("{#{unneeded.join(",")}}").map(&:unlink)
      (libexec/"llvm/lib").glob("libclang.{dylib,so.*}").map(&:unlink)

      # Include needed tools omitted by `LLVM_INSTALL_TOOLCHAIN_ONLY`.
      # Taken from upstream `src/build.py`.
      extra_tools = %w[FileCheck llc llvm-as llvm-dis llvm-link llvm-mc
                       llvm-nm llvm-objdump llvm-readobj llvm-size opt
                       llvm-dwarfdump llvm-dwp]
      (libexec/"llvm/bin").install extra_tools.map { |tool| "build/bin/#{tool}" }

      %w[clang clang++].each do |compiler|
        (libexec/"llvm/bin").install_symlink compiler => "wasm32-#{compiler}"
        (libexec/"llvm/bin").install_symlink compiler => "wasm32-wasi-#{compiler}"
        bin.install_symlink libexec/"llvm/bin/wasm32-#{compiler}"
        bin.install_symlink libexec/"llvm/bin/wasm32-wasi-#{compiler}"
      end
    end

    if OS.ohos?
      # Use Homebrew's LLVM, LLD, and binaryen instead of the bundled copies.
      llvm = formula_opt_prefix("llvm")
      lld = formula_opt_prefix("lld")
      (libexec/"llvm/bin").mkpath
      (libexec/"llvm/lib").install_symlink llvm/"lib/clang" => "clang"
      %w[
        clang clang++ llvm-ar llvm-ranlib llvm-nm llvm-objcopy llvm-objdump
        llvm-readobj llvm-size llvm-strip llvm-as llvm-dis llvm-link llvm-mc
        llvm-dwarfdump llvm-dwp llc opt
      ].each do |tool|
        ln_s llvm/"bin"/tool, libexec/"llvm/bin"/tool if (llvm/"bin"/tool).exist?
      end
      %w[wasm-ld ld.lld].each do |tool|
        ln_s lld/"bin"/tool, libexec/"llvm/bin"/tool if (lld/"bin"/tool).exist?
      end

      %w[clang clang++].each do |compiler|
        ln_s compiler, libexec/"llvm/bin/wasm32-#{compiler}"
        ln_s compiler, libexec/"llvm/bin/wasm32-wasi-#{compiler}"
        bin.install_symlink libexec/"llvm/bin/wasm32-#{compiler}"
        bin.install_symlink libexec/"llvm/bin/wasm32-wasi-#{compiler}"
      end

      libexec.install_symlink formula_opt_prefix("binaryen") => "binaryen"
    end

    resource("binaryen").stage do
      # The binaryen bottle above already provides this resource on OHOS.
      next if OS.ohos?

      system "cmake", "-S", ".", "-B", "build",
                      "-DBUILD_TESTS=OFF",
                      *std_cmake_args(install_prefix: libexec/"binaryen")
      system "cmake", "--build", "build"
      system "cmake", "--install", "build"
    end

    # Delete prebuilt GraalVM image
    if OS.linux? && Hardware::CPU.intel?
      rm_r(libexec/"node_modules/google-closure-compiler-linux")
    # npm reports the platform as `openharmony` and does not install the
    # glibc-only native image on OHOS.
    elsif OS.linux? && Hardware::CPU.arm64? && !OS.ohos?
      rm_r(libexec/"node_modules/google-closure-compiler-linux-arm64")
    elsif OS.mac? && Hardware::CPU.arm?
      rm_r(libexec/"node_modules/google-closure-compiler-macos")
    end

    # Avoid hardcoding the executables we pass to `env_script_all_files` below.
    # Exclude executables with `.py` extensions as the only one without an
    # entry point script is bootstrap.py which should not be exposed.
    emscripts = libexec.children.select do |pn|
      pn.file? && pn.executable? && pn.extname != ".py"
    end

    # Add JAVA_HOME to env_script so that google-closure-compiler can find OpenJDK
    bin.install emscripts
    bin.env_script_all_files libexec, Language::Java.overridable_java_home_env.merge(EMSDK_PYTHON: python3)

    (libexec/"post-install").write <<~SH
      #!/bin/sh
      set -e
      config="#{opt_libexec}/.emscripten"
      [ -e "$config" ] && exit 0
      if [ -e "$HOME/.emscripten" ]; then
        echo "Skipping configuration generation"
        echo "You have a ~/.emscripten configuration file. Remove it and run brew postinstall emscripten"
        exit 0
      fi
      "#{opt_bin}/emcc" --generate-config
      sed -E -i.bak \
        -e "s|^LLVM_ROOT[[:space:]]*[?+:!]?=.*$|LLVM_ROOT='#{opt_libexec}/llvm/bin'|" \
        -e "s|^BINARYEN_ROOT[[:space:]]*[?+:!]?=.*$|BINARYEN_ROOT='#{opt_libexec}/binaryen'|" \
        -e "s|^NODE_JS[[:space:]]*[?+:!]?=.*$|NODE_JS='#{formula_opt_bin("node")}/node'|" \
        "$config"
      rm -f "$config.bak"
    SH
    chmod 0755, libexec/"post-install"
  end

  post_install_steps do
    run "post-install", base: :libexec
  end

  test do
    ENV["EM_CACHE"] = testpath

    # We're targeting WASM, so we don't want to use the macOS SDK here.
    ENV.remove_macosxsdk if OS.mac?
    # Avoid errors on Linux when other formulae like `sdl12-compat` are installed
    ENV.delete "CPATH"

    (testpath/"test.c").write <<~C
      #include <stdio.h>
      int main()
      {
        printf("Hello World!");
        return 0;
      }
    C

    system bin/"emcc", "test.c", "-o", "test.js", "-s", "NO_EXIT_RUNTIME=0", "-O2", "-Werror=version-check"
    assert_equal "Hello World!", shell_output("node test.js").chomp
  end
end
