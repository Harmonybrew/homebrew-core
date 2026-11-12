class Fricas < Formula
  desc "Advanced computer algebra system"
  homepage "https://fricas.github.io"
  url "https://github.com/fricas/fricas/releases/download/1.4.0/fricas-1.4.0-full.tar.bz2"
  sha256 "e113c721aaba673226d0806076a12ec82c07562c2954479443047d4264172514"
  license "BSD-3-Clause"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f2ba07b907c069ea99dc3cdde1a9246df4ef6d9cd4f0b97a794a0cefc67f42d4"
  end

  depends_on "gmp"
  depends_on "libice"
  depends_on "libsm"
  depends_on "libx11"
  depends_on "libxau"
  depends_on "libxdmcp"
  depends_on "libxpm"
  depends_on "libxt"
  depends_on "sbcl"
  depends_on "zstd"

  if OS.ohos?
    # OHOS is musl-based and does not provide the legacy SIGCLD alias.
    patch do
      file "Patches/fricas/0001-ohos-use-sigchld.patch"
    end

    # OHOS' /bin/sh test cannot compare numbers above 32 bits, so configure
    # believes SBCL already has a 4 GiB heap and omits --dynamic-space-size.
    # The algebra build then exhausts the 1 GiB default heap.
    patch do
      file "Patches/fricas/0002-ohos-force-sbcl-heap-size.patch"
    end
  end

  def install
    args = %w[
      --with-lisp=sbcl
      --enable-lisp-core
      --enable-gmp
    ]

    mkdir "build" do
      system "../configure", *std_configure_args, *args
      system "make"
      system "make", "install"
    end
  end

  test do
    assert_match %r{ \(/ \(pi\) 2\)\n},
      pipe_output("#{bin}/fricas -nosman", "integrate(sqrt(1-x^2),x=-1..1)::InputForm")
  end
end
