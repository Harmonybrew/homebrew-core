class QpidProton < Formula
  desc "High-performance, lightweight AMQP 1.0 messaging library"
  homepage "https://qpid.apache.org/proton/"
  license "Apache-2.0"
  revision 1
  head "https://github.com/apache/qpid-proton.git", branch: "main"

  stable do
    url "https://www.apache.org/dyn/closer.lua?path=qpid/proton/0.40.0/qpid-proton-0.40.0.tar.gz"
    mirror "https://archive.apache.org/dist/qpid/proton/0.40.0/qpid-proton-0.40.0.tar.gz"
    sha256 "0acb39e92d947e30175de0969a5b2e479e2983bc3e3d69c835ee5174610e9636"

    patch do
      url "https://github.com/apache/qpid-proton/commit/7be093d8d96104caab3fa858ab9886f23d62ee04.patch?full_index=1"
      sha256 "472f573caf0ed1f545a9ed25a850d5117db857f9ce5cd1d0687022d98cc045f5"
      type :backport
      resolves "https://github.com/apache/qpid-proton/pull/447"
    end
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "8a1e04c9352b82e1c8135d172ef756a496b1f1fa12b73b7469925eef61e5b8cb"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "libuv"
  depends_on "openssl@4"

  uses_from_macos "python" => :build

  deny_network_access!

  def install
    system "cmake", "-S", ".", "-B", "build",
                    "-DBUILD_BINDINGS=",
                    "-DLIB_INSTALL_DIR=#{lib}",
                    "-DCMAKE_INSTALL_RPATH=#{rpath}",
                    "-Dproactor=libuv",
                    *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include "proton/message.h"
      #include "proton/messenger.h"
      int main()
      {
          pn_message_t * message;
          pn_messenger_t * messenger;
          pn_data_t * body;
          message = pn_message();
          messenger = pn_messenger(NULL);
          return 0;
      }
    C
    system ENV.cc, "test.c", "-L#{lib}", "-lqpid-proton", "-o", "test"
    system "./test"
  end
end
