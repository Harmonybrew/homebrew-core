class RiemannClient < Formula
  desc "C client library for the Riemann monitoring system"
  homepage "https://git.madhouse-project.org/algernon/riemann-c-client"
  # Using git checkout to avoid Forgejo upgrades impacting git archive tarballs.
  url "https://git.madhouse-project.org/algernon/riemann-c-client.git",
      tag:      "riemann-c-client-2.2.2",
      revision: "36cf5cde0648c8ae953f7636bedbf6fab02d58ef"
  license "EUPL-1.2"
  head "https://git.madhouse-project.org/algernon/riemann-c-client.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "547014272b3635e99d45a79cc0a09aa1a1852a9f072be534135179a8914767a5"
  end

  depends_on "autoconf" => :build
  depends_on "automake" => :build
  depends_on "libtool" => :build
  depends_on "pkgconf" => :build

  depends_on "json-c"
  depends_on "openssl@4"
  depends_on "protobuf-c"

  def install
    system "autoreconf", "--force", "--install", "--verbose"
    system "./configure", "--with-tls=openssl", *std_configure_args
    system "make"
    system "make", "check"
    system "make", "install"
  end

  test do
    system bin/"riemann-client", "send", "-h"
  end
end
