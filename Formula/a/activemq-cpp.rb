class ActivemqCpp < Formula
  desc "C++ API for message brokers such as Apache ActiveMQ"
  homepage "https://activemq.apache.org/components/cms/"
  url "https://www.apache.org/dyn/closer.lua?path=activemq/activemq-cpp/3.9.5/activemq-cpp-library-3.9.5-src.tar.bz2"
  mirror "https://archive.apache.org/dist/activemq/activemq-cpp/3.9.5/activemq-cpp-library-3.9.5-src.tar.bz2"
  sha256 "6bd794818ae5b5567dbdaeb30f0508cc7d03808a4b04e0d24695b2501ba70c15"
  license "Apache-2.0"
  revision 4

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "da919d56e05c58d30fe19da144497ce2ba4c2ee33cf205c8c9ba4ab6d1c5fdc9"
  end

  depends_on "pkgconf" => :build
  depends_on "apr"
  depends_on "openssl@4"

  # Fix -flat_namespace being used on Big Sur and later.
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/387bb81ddd33238404a43182d6daf36de73247e9/Patches/libtool/configure-big_sur.diff"
    sha256 "35acd6aebc19843f1a2b3a63e880baceb0f5278ab1ace661e57a502d9d78c93c"
    type :unofficial
  end

  # Backport commit which allows us to build with OpenSSL 4:
  # https://github.com/apache/activemq-cpp/commit/9c4df93026a777a86f9c886b538b454b4c32ba4e
  # This uses a local patch to drop README.txt and RPM spec diff that don't exist in tarball.
  patch :p2 do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/ea8bad7b/Patches/activemq-cpp/9c4df93026a777a86f9c886b538b454b4c32ba4e.diff"
    sha256 "20361c53a5b43832e9533dbd7a4c463f498ddb110a923c98971efbead4c131f6"
    type :backport
  end

  # OpenHarmony: fix ServerSocket::accept() returning EAGAIN immediately when
  # SO_RCVTIMEO is set (musl does not block on accept with timeout), and fix
  # SIGSEGV on process exit when a decaf Thread was used before shutdownLibrary.
  if OS.ohos?
    patch do
      file "Patches/activemq-cpp/0001-fix-accept-eagain-ohos.patch"
    end
    patch do
      file "Patches/activemq-cpp/0002-fix-thread-shutdown-segv.patch"
    end
  end

  deny_network_access!

  def install
    system "./configure", "--prefix=#{prefix}"
    system "make"
    system "make", "install"
  end

  test do
    system bin/"activemqcpp-config", "--version"
  end
end
