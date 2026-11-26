class Metals < Formula
  desc "Scala language server"
  homepage "https://scalameta.org/metals/"
  url "https://github.com/scalameta/metals/archive/refs/tags/v1.6.9.tar.gz"
  sha256 "31b53eddde4ea6f9ea2fb743c8b83979fcba8c96429a6d3d23390446542bb200"
  license "Apache-2.0"

  # Some version tags don't become a release, so it's necessary to check the
  # scala-lang instead.
  livecheck do
    url "https://index.scala-lang.org/api/v1/projects/scalameta/metals/versions/latest"
    regex(/"(\d+(?:\.\d+)+)"/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "51b44cf927f84fae93e7dabb86eaf1e63952721b02a591ba816c5322dacde96e"
  end

  depends_on "sbt" => :build
  depends_on "openjdk@25"

  def install
    ENV["CI"] = "TRUE"
    ENV["JAVA_HOME"] = Language::Java.java_home("25")
    ENV.prepend_path "PATH", formula_opt_bin("openjdk@25")
    inreplace "build.sbt", /version ~=.+?,/m, "version := \"#{version}\","

    system "sbt", "package"

    # Following Arch AUR to get the dependencies.
    dep_pattern = /^.+?Attributed\((.+?\.jar)\).*$/
    sbt_deps_output = Utils.safe_popen_read("sbt 'show metals/dependencyClasspath' 2>/dev/null")
    deps_jars = sbt_deps_output.lines.grep(dep_pattern) { |line| line.strip.gsub(dep_pattern, '\1') }
    deps_jars.each do |jar|
      (libexec/"lib").install jar
    end

    (libexec/"lib").install buildpath.glob("metals/target/scala-*/metals_*-#{version}.jar")
    (libexec/"lib").install buildpath.glob("metals-mcp/target/scala-*/metals-mcp_*-#{version}.jar")
    (libexec/"lib").install buildpath.glob("mtags/target/scala-*/mtags_*-#{version}.jar")
    (libexec/"lib").install buildpath.glob("mtags-shared/target/scala-*/mtags-shared_*-#{version}.jar")
    (libexec/"lib").install "mtags-interfaces/target/mtags-interfaces-#{version}.jar"

    args = %W[-cp "#{libexec/"lib"}/*" scala.meta.metals.Main]
    mcp_args = %W[-cp "#{libexec/"lib"}/*" scala.meta.metals.McpMain]
    env = Language::Java.overridable_java_home_env("25")
    env["PATH"] = "$JAVA_HOME/bin:$PATH"
    (bin/"metals").write_env_script "java", args.join(" "), env
    (bin/"metals-mcp").write_env_script "java", mcp_args.join(" "), env
  end

  test do
    require "open3"
    json = <<~JSON
      {
        "jsonrpc": "2.0",
        "id": 1,
        "method": "initialize",
        "params": {
          "rootUri": null,
          "capabilities": {}
        }
      }
    JSON
    Open3.popen3(bin/"metals") do |stdin, stdout, _e, w|
      stdin.write "Content-Length: #{json.size}\r\n\r\n#{json}"
      sleep 3
      assert_match(/^Content-Length: \d+/i, stdout.readline)
      Process.kill("KILL", w.pid)
    end

    assert_match "Error: --workspace is required", shell_output("#{bin}/metals-mcp 2>&1", 1)
  end
end
