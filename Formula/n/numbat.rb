class Numbat < Formula
  desc "Statically typed programming language for scientific computations"
  homepage "https://numbat.dev/"
  url "https://github.com/sharkdp/numbat/archive/refs/tags/v1.24.0.tar.gz"
  sha256 "03c84d1d30bce73f2fcbfa79c8df51e580293918fef9c35966b158eaae234a08"
  license any_of: ["Apache-2.0", "MIT"]
  head "https://github.com/sharkdp/numbat.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "320b4765ccba8185bb2ca19546d6250d56da146c034cb61f1347d23b7d6c56f2"
  end

  depends_on "rust" => :build

  if OS.ohos?
    # OHOS has no system time zone database, so jiff cannot resolve the "UTC"
    # suffix used by the bundled datetime modules. Parse it as a zero offset.
    patch do
      file "Patches/numbat/0001-ohos-datetime-utc-fallback.patch"
    end
  end

  deny_network_access!

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["NUMBAT_SYSTEM_MODULE_PATH"] = "#{pkgshare}/modules"
    system "cargo", "install", *std_cargo_args(path: "numbat-cli")

    pkgshare.install "numbat/modules"
  end

  test do
    (testpath/"test.nbt").write <<~NBT
      print("pi = {pi}")
    NBT

    output = shell_output("#{bin}/numbat test.nbt")

    assert_equal "pi = 3.14159", output.chomp
  end
end
