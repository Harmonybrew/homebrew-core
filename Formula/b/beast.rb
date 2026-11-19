class Beast < Formula
  desc "Bayesian Evolutionary Analysis Sampling Trees"
  homepage "https://beast.community/"
  url "https://github.com/beast-dev/beast-mcmc/archive/refs/tags/v10.6.0.tar.gz"
  sha256 "1b012f15d90438a532950e5156ba495f763157478edd46853b763ac53a0831af"
  license "LGPL-2.1-or-later"
  head "https://github.com/beast-dev/beast-mcmc.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "be2314244835f5ca8e6293cb4d70d9216422d06d87ef957a873264bc177c0235"
  end

  depends_on "ant" => :build
  depends_on "beagle"
  depends_on "openjdk@25"

  deny_network_access!

  def install
    ENV["JAVA_HOME"] = Language::Java.java_home("25")
    system "ant"
    system "ant", "package-linux", "-f", "build_release.xml"
    libexec.install Dir["release/Linux/BEAST_X_v*/*"]
    pkgshare.install_symlink libexec/"examples"
    bin.install Dir[libexec/"bin/*"]

    env = Language::Java.overridable_java_home_env("25")
    env["PATH"] = "${JAVA_HOME}/bin:${PATH}" if OS.linux?
    bin.env_script_all_files libexec/"bin", env
    inreplace libexec/"bin/beast", "/usr/local", HOMEBREW_PREFIX
  end

  test do
    cp pkgshare/"examples/TestXML/ClockModels/testUCRelaxedClockLogNormal.xml", testpath

    # Run fewer generations to speed up tests
    inreplace "testUCRelaxedClockLogNormal.xml", 'chainLength="10000000"',
                                                 'chainLength="100000"'

    system bin/"beast", "testUCRelaxedClockLogNormal.xml"

    samples = (testpath/"testUCRelaxedClockLogNormal.log").read.lines.reject { |line| line.start_with?("#") }
    columns = samples.shift.split
    result = columns.zip(samples.last.split).to_h
    assert_equal "100000", result.fetch("state")
    %w[posterior prior likelihood].each do |statistic|
      assert Float(result.fetch(statistic)).finite?, "Non-finite #{statistic}"
    end
    assert_in_delta Float(result.fetch("prior")) + Float(result.fetch("likelihood")),
                    Float(result.fetch("posterior")), 1e-5
  end
end
