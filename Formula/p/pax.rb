class Pax < Formula
  desc "Portable Archive Interchange archive tool"
  homepage "https://mbsd.evolvis.org/pax.htm"
  url "https://mbsd.evolvis.org/MirOS/dist/mir/cpio/paxmirabilis-20240817.tgz"
  sha256 "e955d5d3af97aede0a3f463a9a59b83e8d1083aaf142eb6f388c549a7d182e6b"
  license "MirOS"
  revision 1

  livecheck do
    url "https://mbsd.evolvis.org/MirOS/dist/mir/cpio"
    regex(/href=.*?paxmirabilis[._-]v?(\d+(?:\.\d+)*)\.t/i)
  end

  keg_only :provided_by_macos

  # muslext supplies fts(3), which musl libc does not export.
  depends_on "muslext" if OS.ohos?

  def install
    if OS.ohos?
      ENV.append "LDFLAGS", "-Wl,--no-as-needed -lmuslext"
      ENV.append "LIBS", "-lmuslext"
      # OHOS headers do not declare reallocarray(3); Build.sh's probe accepts
      # clang's implicit declaration, so force the bundled fallback.
      ENV["HAVE_REALLOCARRAY"] = "0"
    end

    mkdir "build" do
      system "sh", "../Build.sh", "-r", "-tpax"
      bin.install "pax"
    end
  end

  test do
    (testpath/"foo").write "test"
    system bin/"pax", "-f", testpath/"foo.pax", "-w", testpath/"foo"
    rm testpath/"foo"
    system bin/"pax", "-f", testpath/"foo.pax", "-r"
    assert_path_exists testpath/"foo"
  end
end
