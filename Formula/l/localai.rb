class Localai < Formula
  desc "OpenAI alternative"
  homepage "https://localai.io"
  url "https://github.com/mudler/LocalAI/releases/download/v5.0.0/LocalAI-v5.0.0-source.tar.gz"
  sha256 "8879ff68b4356bef0c14997609d2e9740c4fbbbe62e8428e621286b9c5aaf42e"
  license "MIT"
  head "https://github.com/mudler/LocalAI.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2627aedcfec3d9c3945a183ad13d968e3cfa9aabcf45cf1f212bbba3301f3b41"
  end

  depends_on "go" => :build
  depends_on "node" => :build
  depends_on "protobuf" => :build
  depends_on "protoc-gen-go" => :build
  depends_on "protoc-gen-go-grpc" => :build

  if OS.ohos?
    # OHOS: use the WASM build of lightningcss for the React UI.
    patch do
      file "Patches/localai/0001-ohos-lightningcss-wasm.patch"
    end
  end

  def install
    ENV["SDKROOT"] = MacOS.sdk_path if OS.mac?

    # `npm install` resolves the WASM lightningcss override below; the
    # upstream lockfile still pins the native package.
    rm "core/http/react-ui/package-lock.json" if OS.ohos?

    system "make", "build", "VERSION=#{version}"
    bin.install "local-ai"
  end

  test do
    addr = "127.0.0.1:#{free_port}"

    # The add-on owner opens `/` at startup, which the Linux test sandbox denies
    pid = spawn bin/"local-ai", "run", "--address", addr, "--addons-enabled=false"
    sleep 5

    begin
      response = shell_output("curl -s -i #{addr}/readyz")
      assert_match "HTTP/1.1 200 OK", response
    ensure
      Process.kill("TERM", pid)
      Process.wait(pid)
    end
  end
end
