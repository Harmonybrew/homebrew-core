class Fnm < Formula
  desc "Fast and simple Node.js version manager"
  homepage "https://github.com/Schniz/fnm"
  url "https://github.com/Schniz/fnm/archive/refs/tags/v1.39.0.tar.gz"
  sha256 "224081a677a02acd9f972885e824a98fa3843f5b778b28400ad5af97752f6127"
  license "GPL-3.0-only"
  head "https://github.com/Schniz/fnm.git", branch: "master"
  revision 2

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7621da83189f40ac505cf6f1432b0085833678b5a65c8022831d835452439be9"
  end

  depends_on "rust" => :build

  on_linux do
    depends_on "zlib-ng-compat"
  end

  if OS.ohos?
    # OHOS is target_os = "linux" with target_env = "ohos"; teach fnm's
    # system_info.rs to report "openharmony" instead of falling back to "linux".
    patch do
      file "Patches/fnm/0001-support-ohos.patch"
    end
  end

  # `test do` block downloads a Node.js release
  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args

    generate_completions_from_executable(bin/"fnm", "completions", "--shell")
  end

  def caveats
    return unless OS.ohos?

    <<~EOS
      On OpenHarmony, the support tier of Node.js is currently marked
      as "Experimental", so the official distribution source
      nodejs.org/dist does not publish OpenHarmony binaries. You must
      specify a third-party distribution source to install OpenHarmony
      builds via fnm:

        export FNM_NODE_DIST_MIRROR="https://ohos-node.com/dist"

      This distribution source is maintained by a third-party
      developer. It is maintained neither by the official Node.js
      project nor by the official Harmonybrew project, and Harmonybrew
      makes no security guarantees about it. Please use it with caution.

      Add the following to your shell profile e.g. ~/.profile or ~/.zshrc:
        eval "$(fnm env)"
    EOS
  end

  test do
    if OS.ohos?
      # Official nodejs.org/dist publishes no OpenHarmony builds, so only the
      # version self-check runs here (see caveats for installing Node builds).
      system bin/"fnm", "--version"
    else
      system bin/"fnm", "install", "19.0.1"
      assert_match "v19.0.1", shell_output("#{bin}/fnm exec --using=19.0.1 -- node --version")
    end
  end
end
