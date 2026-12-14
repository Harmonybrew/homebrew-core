class Jags < Formula
  desc "Just Another Gibbs Sampler for Bayesian MCMC simulation"
  homepage "https://mcmc-jags.sourceforge.io"
  url "https://downloads.sourceforge.net/project/mcmc-jags/JAGS/5.x/Source/JAGS-5.0.3.tar.gz"
  sha256 "008af6ef47bc0e4407fc038f25f77dcb8c2fc561f93cd566f0a7411eab5f00a2"
  license "GPL-2.0-only"

  livecheck do
    url :stable
    regex(%r{url=.*?/JAGS[._-]v?(\d+(?:\.\d+)+)\.t}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8a27f042dd7976bde3b2da1d5848fb75fa2a9f18b14bb62d005e3fa8fdd06935"
  end

  if OS.ohos?
    # OpenHarmony's musl libc does not provide the glibc-specific error_t type
    # used by the bundled libltdl argz fallback.
    patch do
      file "Patches/jags/0001-ohos-define-error-t.patch"
    end
  end

  depends_on "pkgconf" => :build
  depends_on "gcc"
  depends_on "openblas"

  deny_network_access!

  def install
    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    (testpath/"model.bug").write <<~EOS
      data {
        obs <- 1
      }
      model {
        parameter ~ dunif(0,1)
        obs ~ dbern(parameter)
      }
    EOS
    (testpath/"script").write <<~EOS
      model in model.bug
      compile
      initialize
      monitor parameter
      update 100
      coda *
    EOS
    system bin/"jags", "script"
  end
end
