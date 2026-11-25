class JenkinsLts < Formula
  desc "Extendable open source continuous integration server"
  homepage "https://www.jenkins.io/"
  url "https://get.jenkins.io/war-stable/2.580.2/jenkins.war"
  sha256 "d98032d2401c540a35613a82ed358921fcf3166d5e6eaaaf60a7941845be3251"
  license "MIT"

  livecheck do
    url "https://www.jenkins.io/download/"
    regex(%r{href=.*?/war-stable/v?(\d+(?:\.\d+)+)/jenkins\.war}i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "526eae5e3d096bd0973fd15f206af82bc8f4af15f370d9ac78245c0f5a30d0e6"
  end

  depends_on "openjdk@21"

  if OS.ohos?
    # The CI image has no system fonts. This is test-only data and is never
    # installed into the keg.
    resource "jenkins-lts-font", :test do
      url "https://fonts.gstatic.com/s/roboto/v18/KFOmCnqEu92Fr1Mu4mxP.ttf"
      sha256 "466989fd178ca6ed13641893b7003e5d6ec36e42c2a816dee71f87b775ea097f"
    end
  end

  def install
    system formula_opt_bin("openjdk@21")/"jar", "xvf", "jenkins.war"
    libexec.install "jenkins.war", "WEB-INF/lib/cli-#{version}.jar"
    bin.write_jar_script libexec/"jenkins.war", "jenkins-lts", java_version: "21"
    bin.write_jar_script libexec/"cli-#{version}.jar", "jenkins-lts-cli", java_version: "21"
  end

  def caveats
    <<~EOS
      Note: When using launchctl the port will be 8080.
    EOS
  end

  service do
    run [
      formula_opt_bin("openjdk@21")/"java",
      "-Dmail.smtp.starttls.enable=true",
      "-jar",
      opt_libexec/"jenkins.war",
      "--httpListenAddress=127.0.0.1",
      "--httpPort=8080",
    ]
  end

  test do
    if OS.ohos?
      fonts = testpath/"fonts"
      fonts.mkpath
      resource("jenkins-lts-font").stage fonts
      (testpath/"fonts.conf").write <<~XML
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <dir>#{fonts}</dir>
        </fontconfig>
      XML
      ENV["FONTCONFIG_FILE"] = (testpath/"fonts.conf").to_s
    end

    ENV["JENKINS_HOME"] = testpath
    ENV.prepend "_JAVA_OPTIONS", "-Djava.io.tmpdir=#{testpath}"

    port = free_port
    spawn bin/"jenkins-lts", "--httpPort=#{port}"

    output = shell_output("curl --silent --retry 5 --retry-connrefused localhost:#{port}/")
    assert_match(/Welcome to Jenkins!|Unlock Jenkins|Authentication required/, output)
  end
end
