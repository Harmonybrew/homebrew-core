class RabbitmqC < Formula
  desc "C AMQP client library for RabbitMQ"
  homepage "https://github.com/alanxz/rabbitmq-c"
  url "https://github.com/alanxz/rabbitmq-c/archive/refs/tags/v0.18.2.tar.gz"
  sha256 "eacc03355e911d7b03fbc7ba34a33ea8c7d7f416511cb25d580d6a0a7dcd058b"
  license "MIT"
  head "https://github.com/alanxz/rabbitmq-c.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "779ae328e957d495db8fce4d576c976b20281abd7a81e86b015aa7a0f45b400b"
  end

  depends_on "cmake" => :build
  # HarmonyOS: xmlto calls getopt(1), which needs GNU long-option support on OHOS.
  depends_on "gnu-getopt" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "xmlto" => :build
  depends_on "openssl@4"
  depends_on "popt"

  deny_network_access!

  def install
    # HarmonyOS: expose GNU getopt to xmlto (invoked during the tools docs build).
    ENV.prepend_path "PATH", Formula["gnu-getopt"].opt_bin if OS.ohos?
    ENV["XML_CATALOG_FILES"] = etc/"xml/catalog"
    system "cmake", "-S", ".", "-B", "build",
                    "-DBUILD_API_DOCS=OFF",
                    "-DBUILD_EXAMPLES=OFF",
                    "-DBUILD_TESTS=OFF",
                    "-DBUILD_TOOLS=ON",
                    "-DBUILD_TOOLS_DOCS=ON",
                    "-DCMAKE_INSTALL_RPATH=#{rpath}",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    system bin/"amqp-get", "--help"
  end
end
