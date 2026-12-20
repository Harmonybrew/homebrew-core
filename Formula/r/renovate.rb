class Renovate < Formula
  desc "Automated dependency updates. Flexible so you don't need to be"
  homepage "https://github.com/renovatebot/renovate"
  url "https://registry.npmjs.org/renovate/-/renovate-45.44.0.tgz"
  sha256 "367fb3a7e74f89451137b5ca1adddbc96638420c01362bcae4aa9ba14b691be4"
  license "AGPL-3.0-only"

  # livecheck needs to surface multiple versions for version throttling but
  # there are thousands of renovate releases on npm. The package page showing
  # versions is several MB in size (and the registry response is 10x that),
  # so curl can time out before the response finishes. This checks releases on
  # GitHub as a workaround, as it provides information on multiple versions
  # but has a much smaller size.
  livecheck do
    url :homepage
    strategy :github_releases
    throttle 10
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3698a5852554ded80f112009c244e9141a2a7303ae6ee112eb55dc3bd9096092"
  end

  depends_on "node@24"

  uses_from_macos "git", since: :monterey # needs git >= 2.33.0 (Apple Git-136)

  def install
    # `std_npm_args` adds `--min-release-age=1` (Homebrew's one-day release
    # cooldown). Renovate pins exact dependency versions and publishes several
    # times a day, so a freshly published dependency (e.g.
    # `@renovatebot/base-image`) has no version old enough to satisfy the gate
    # and `npm install` fails with ETARGET. Passing `--min-release-age=0` last
    # disables the gate for this install.
    system "npm", "install", *std_npm_args, "--min-release-age=0"
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    # Renovate filters child env vars, so Homebrew's git shim cannot run.
    ENV.remove "PATH", HOMEBREW_SHIMS_PATH/"shared"
    system bin/"renovate", "--platform=local", "--enabled=false"
  end
end
