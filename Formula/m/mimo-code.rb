class MimoCode < Formula
  desc "AI coding agent with cross-session memory"
  homepage "https://github.com/XiaomiMiMo/MiMo-Code"
  url "https://github.com/XiaomiMiMo/MiMo-Code/archive/refs/tags/v0.1.18.tar.gz"
  sha256 "25256c3174b71191e33a5bf28f80faa21f16dcc8f0b3d8ba041f83b5f0101a81"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2a0c128d95035b79367810720d525431772346959d32f1e671c0518e4d3f2865"
  end

  depends_on "bun" => :build
  depends_on "ripgrep"

  uses_from_macos "python" => :build # for node-gyp

  if OS.ohos?
    # Upstream's Bun build script has no OpenHarmony target. Add one and embed
    # the native OHOS Bun runtime instead of an unsupported cross-compile target.
    patch do
      file "Patches/mimo-code/0001-ohos-bun-build-target.patch"
    end
  end

  on_linux do
    depends_on "icu4c@79" unless OS.ohos?
  end

  if OS.ohos?
    resource "opentui" do
      url "https://github.com/anomalyco/opentui/archive/refs/tags/v0.1.101.tar.gz"
      sha256 "32c9fcdeb16c40e48c886fc2a57b1de2166c1e790357c964cd27313bcc560e02"
    end

    # opentui 0.1.101 requires Zig 0.15.2. The tap currently provides Zig 0.17
    # and zig@0.16, neither of which is compatible with opentui's build. Pin the
    # standalone toolchain here; switch this to a depends_on "zig" once the tap
    # carries a compatible version or opentui supports a newer Zig.
    resource "zig" do
      url "https://ziglang.org/download/0.15.2/zig-aarch64-linux-0.15.2.tar.xz"
      sha256 "958ed7d1e00d0ea76590d27666efbf7a932281b3d7ba0c6b01b0ff26498f667f"
    end
  end

  def install
    ENV["MIMOCODE_VERSION"] = version.to_s
    ENV["MIMOCODE_CHANNEL"] = "latest"

    # The build refuses any Bun other than the exact `packageManager` pin, so pin the brewed one
    bun_version = Formula["bun"].version
    inreplace "package.json", /"packageManager": "bun@[\d.]+"/, "\"packageManager\": \"bun@#{bun_version}\""

    system "bun", "install", "--frozen-lockfile"

    # There is no @opentui/core-openharmony-* package. Build the native library
    # from source, place it in the linux-arm64 package, and expose that package
    # under the name this platform resolves when bundling and at runtime.
    if OS.ohos?
      opentui = Pathname.glob("node_modules/.bun/@opentui+core@*/node_modules/@opentui").first
      odie "Unable to locate @opentui/core in node_modules" if opentui.nil?

      zig_dir = buildpath/"zig"
      resource("zig").stage(zig_dir)
      zig = zig_dir/"zig"
      odie "Unable to locate Zig" unless zig.exist?

      opentui_build = buildpath/"opentui"
      resource("opentui").stage(opentui_build)
      zig_build = Pathname.glob("#{opentui_build}/**/build.zig").first&.dirname
      odie "Unable to locate opentui build.zig" if zig_build.nil?
      # The OHOS target currently uses emulated TLS, whose runtime symbols are
      # unavailable in Bun. Use the musl target for native TLS instead; switch
      # back to aarch64-linux-ohos once Zig can disable emulated TLS.
      Dir.chdir(zig_build) do
        system zig, "build", "-Dtarget=aarch64-linux-musl", "-Doptimize=ReleaseFast"
      end
      native = zig_build/"lib/aarch64-linux-musl/libopentui.so"
      odie "Unable to build native opentui library" unless native.exist?

      cp native, opentui/"core-linux-arm64/libopentui.so"

      ln_sf "core-linux-arm64", opentui/"core-openharmony-arm64"
    end

    cd "packages/cli" do
      system "bun", "--bun", "./script/build.ts", "--single", "--skip-install"
      bin.install Pathname.pwd.glob("dist/mimocode-*/bin/mimo").first
    end
  end

  test do
    ENV["MIMOCODE_DISABLE_AUTOUPDATE"] = "1"
    ENV["MIMOCODE_DISABLE_MODELS_FETCH"] = "1"

    assert_match version.to_s, shell_output("#{bin}/mimo --version")
    assert_match "mimo", shell_output("#{bin}/mimo models")
  end
end
