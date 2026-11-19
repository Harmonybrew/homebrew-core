class Jadx < Formula
  desc "Dex to Java decompiler"
  homepage "https://github.com/skylot/jadx"
  url "https://github.com/skylot/jadx/archive/refs/tags/v1.5.7.tar.gz"
  sha256 "c2ed4c394d65364447f2c8aa915de42ab9a45e638ec112918efb4c100751e194"
  license "Apache-2.0"
  compatibility_version 1
  head "https://github.com/skylot/jadx.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "899fd38ca531b117f1c01663a8aa58f9effd31190352552a8d0d0b2980d001e1"
  end

  depends_on "gradle" => :build
  depends_on "openjdk"

  def install
    ENV["JADX_VERSION"] = version.to_s if build.stable?

    system "gradle", "clean", "dist"
    libexec.install Dir["build/jadx/*"]
    # HarmonyOS: dev.dirs library doesn't recognize HarmonyOS, set os.name=Linux
    if OS.ohos?
      inreplace [libexec/"bin/jadx", libexec/"bin/jadx-gui"] do |s|
        s.gsub!(/^DEFAULT_JVM_OPTS='/, %q{DEFAULT_JVM_OPTS='"-Dos.name=Linux" })
      end
    end

    bin.install libexec/"bin/jadx"
    bin.install libexec/"bin/jadx-gui"
    bin.env_script_all_files libexec/"bin", Language::Java.overridable_java_home_env
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/jadx --version")

    resource "homebrew-test.apk" do
      url "https://raw.githubusercontent.com/facebook/redex/fa32d542d4074dbd485584413d69ea0c9c3cbc98/test/instr/redex-test.apk"
      sha256 "7851cf2a15230ea6ff076639c2273bc4ca4c3d81917d2e13c05edcc4d537cc04"
    end

    resource("homebrew-test.apk").stage do
      system bin/"jadx", "-d", "out", "redex-test.apk"
    end
  end
end
