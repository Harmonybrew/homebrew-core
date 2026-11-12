class Typescript < Formula
  desc "Language for application scale JavaScript development"
  homepage "https://www.typescriptlang.org/"
  url "https://github.com/microsoft/TypeScript/archive/refs/tags/v7.0.2.tar.gz"
  sha256 "8472f284b1465f5c4826a64c88853eccba667446f31a435ed1d0b28d373dbc0b"
  license "Apache-2.0"
  revision 1
  compatibility_version 1

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0aca10ebaaf6981bf4264e5ea0a0f2737674dd4cfe131a7544a4aaa23f57090a"
  end

  depends_on "go" => :build
  depends_on "node" => :build

  if OS.ohos?
    depends_on "dprint" => :build

    patch do
      file "Patches/typescript/0001-ohos-platform.patch"
    end

    # The HongMeng kernel kills processes that probe disallowed
    # syscalls (SIGSYS); skip fanotify and fall back to inotify.
    patch do
      file "Patches/typescript/0002-ohos-fanotify.patch"
    end
  end

  deny_network_access!

  def fetch
    system "go", "mod", "download", "-C", "tsc"
    cd "tsc" do
      system "npm", "ci", "--ignore-scripts"
      if OS.ohos?
        # The npm dprint package has no OHOS binary; use the brewed CLI.
        ln_sf formula_opt_bin("dprint")/"dprint", "node_modules/dprint/dprint"
      end
      # the build's codegen resolves dprint plugins from the npm registry at
      # runtime; run it once here to populate dprint's plugin cache
      system "npm", "run", "generate", "--workspace=@typescript/native-preview"
    end
  end

  def install
    cd "tsc" do
      # Upstream stamps the built package.json with the current commit, which
      # is unavailable when building from a release tarball.
      inreplace "Herebyfile.mjs" do |s|
        s.gsub!(/^[ \t]*const \{ stdout: gitHead \} = await \$pipe`git rev-parse HEAD`;\R/, "")
        s.gsub!(/^[ \t]*inputPackageJson\.gitHead = gitHead;\R/, "")
      end

      # Without `--forRelease` upstream packs the host platform package only.
      system "./node_modules/.bin/hereby", "native-preview:pack-packages"
    end

    cd "tsc/built/npm/typescript" do
      # The `typescript` package only lists the platform package as an optional
      # dependency, so install the locally built one instead of the registry's.
      platform_package = Pathname.glob("../typescript-*.tgz").fetch(0)
      system "npm", "install", *std_npm_args, "--omit=optional", platform_package
    end

    # Prefer the native executable over the Node launcher that wraps it.
    bin.install_symlink libexec.glob("lib/node_modules/@typescript/typescript-*/lib/tsc")
  end

  test do
    (testpath/"test.ts").write <<~TYPESCRIPT
      class Test {
        greet() {
          return "Hello, world!";
        }
      };
      var test = new Test();
      document.body.innerHTML = test.greet();
    TYPESCRIPT

    system bin/"tsc", "test.ts"
    assert_path_exists testpath/"test.js", "test.js was not generated"
    assert_match "document.body.innerHTML = test.greet();", (testpath/"test.js").read

    assert_match version.to_s, shell_output("#{bin}/tsc --version")
  end
end
