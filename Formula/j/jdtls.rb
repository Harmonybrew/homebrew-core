class Jdtls < Formula
  include Language::Python::Shebang

  desc "Java language specific implementation of the Language Server Protocol"
  homepage "https://github.com/eclipse-jdtls/eclipse.jdt.ls"
  url "https://www.eclipse.org/downloads/download.php?file=/jdtls/milestones/1.61.0/jdt-language-server-1.61.0-202609031315.tar.gz"
  version "1.61.0"
  sha256 "338e7e73d61836651ba2453919a0d34fa763eb4e7c03342092309bffb8934c64"
  license "EPL-2.0"
  revision 1
  version_scheme 1

  livecheck do
    url "https://download.eclipse.org/jdtls/milestones/"
    regex(%r{href=.*?/v?(\d+(?:\.\d+)+)/?["' >]}i)
  end

  no_autobump! because: :incompatible_version_format

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d35e73c8886decea4cabf7191ea74400c7854815704d73365204484ccb1a8bca"
  end

  depends_on "openjdk"
  depends_on "python@3.14"

  def install
    libexec.install buildpath.glob("*") - buildpath.glob("config*win*")
    rewrite_shebang detected_python_shebang, libexec/"bin/jdtls"
    if OS.ohos?
      # On OpenHarmony the JVM reports an os.name that matches no branch of
      # the JNA bundle's osgi.native filter (Equinox), so the
      # Eclipse platform fails to start. Force os.name=Linux so the
      # linux-aarch64 natives are selected. A user-provided
      # JAVA_TOOL_OPTIONS is preserved.
      env = Language::Java.overridable_java_home_env
      env[:JAVA_TOOL_OPTIONS] = "${JAVA_TOOL_OPTIONS:+$JAVA_TOOL_OPTIONS }-Dos.name=Linux"
      (bin/"jdtls").write_env_script libexec/"bin/jdtls", env
    else
      (bin/"jdtls").write_env_script libexec/"bin/jdtls", Language::Java.overridable_java_home_env
    end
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

    Open3.popen3(bin/"jdtls", "-configuration", testpath/"config", "-data", testpath/"data") do |stdin, stdout, _e, w|
      stdin.write "Content-Length: #{json.size}\r\n\r\n#{json}"
      sleep 3
      assert_match(/^Content-Length: \d+/i, stdout.readline)
      Process.kill("KILL", w.pid)
    end
  end
end
