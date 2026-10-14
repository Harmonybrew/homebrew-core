class Binutils < Formula
  desc "GNU binary tools for native development"
  homepage "https://www.gnu.org/software/binutils/binutils.html"
  url "https://ftpmirror.gnu.org/binutils/binutils-2.47.tar.bz2"
  mirror "https://ftp.gnu.org/gnu/binutils/binutils-2.47.tar.bz2"
  sha256 "3068128c75cda9f898ccb4211d360246e8e195ffcc9dfb655b23ae23a54800e8"
  license all_of: ["GPL-2.0-or-later", "GPL-3.0-or-later", "LGPL-2.0-or-later", "LGPL-3.0-only"]
  revision 4
  compatibility_version 1

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e01e3f81b0ef4e589b1e1b7a900722d57572b17dfb5fde6c7a4dcce15c8dca5d"
  end

  keg_only :shadowed_by_macos, "Apple's CLT provides the same tools"

  depends_on "pkgconf" => :build
  depends_on "zstd"

  uses_from_macos "bison" => :build

  on_linux do
    depends_on "zlib-ng-compat"
  end

  conflicts_with "llvm-gcc-compat", because: "both install `ld` binaries"

  skip_clean "etc/ld.so.conf"

  link_overwrite "bin/dwp"

  if OS.ohos?
    # OHOS patches:
    #
    #   0001: Give the linked output the `.codesign` section that OHOS
    #         requires before it will execute or dlopen an ELF.  The signer is
    #         ohos-selfsign's `selfsign` (0BSD), vendored into `ld` and called
    #         in-process, so nothing is spawned per link.  Signing is on by
    #         default and `--no-code-sign` turns it off.
    #
    #   0002: Keep the zero-length terminator at the end of the linked
    #         `.eh_frame`.  GNU ld normally keeps the one from crtend.o, but on
    #         OHOS the C library's crtn.o is linked after it and has no
    #         terminator of its own, so bfd dropped the last one; readers of the
    #         section (libgcc's frame registration, e.g. on the way into a C++
    #         program) then walked past its end and crashed.
    #
    #   0003: `gprofng` only supports glibc, so the top-level `configure` skips
    #         it for `*-musl*` targets.  Treat OHOS the same way, now that the
    #         triple below is pinned instead of being inferred as `-musl`.
    patch do
      file "Patches/binutils/0001-ohos-code-sign.patch"
    end

    patch do
      file "Patches/binutils/0002-ohos-eh-frame-terminator.patch"
    end

    patch do
      file "Patches/binutils/0003-ohos-skip-gprofng.patch"
    end
  end

  deny_network_access!

  def install
    args = %W[
      --disable-default-execstack
      --disable-nls
      --disable-werror
      --enable-64-bit-bfd
      --enable-default-hash-style=gnu
      --enable-deterministic-archives
      --enable-multilib
      --enable-new-dtags
      --enable-plugins
      --enable-relro
      --enable-shared
      --enable-targets=all
      --infodir=#{info}
      --mandir=#{man}
      --with-bugurl=#{tap.issues_url}
      --with-system-zlib
      --with-zstd
    ]
    if OS.ohos?
      # Let the ARM targets interoperate, and skip the Ada compiler probe whose
      # test compilation forks endlessly here.
      args << "--enable-interwork"
      args << "acx_cv_cc_gcc_supports_ada=no"
      # Use the platform's own triple, like the rest of the toolchain, rather than
      # letting `config.guess` report the C library (`aarch64-unknown-linux-musl`).
      args << "--build=aarch64-unknown-linux-ohos"
      args << "--host=aarch64-unknown-linux-ohos"
      args << "--target=aarch64-unknown-linux-ohos"
    end

    system "./configure", *args, *std_configure_args
    system "make", "tooldir=#{prefix}"
    system "make", "tooldir=#{prefix}", "install"

    # libbfd and libopcodes shouldn't be dynamically linked by external binaries.
    # This modification is similar to the decision made by Arch Linux and Fedora.
    rm([lib/shared_library("libbfd"), lib/shared_library("libopcodes")])

    if OS.mac?
      bin.each_child do |f|
        bin.install_symlink f => "g#{f.basename}"
      end
    else
      # Reduce the size of the bottle.
      bin_files = bin.children.select(&:elf?)
      system "strip", *bin_files, *lib.glob("*.a")

      # Allow ld to find brew glibc. A broken symlink falls back to /etc/ld.so.conf
      (prefix/"etc").install_symlink etc/"ld.so.conf"
    end
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/strings #{bin}/strings")
    assert_predicate prefix/"etc/ld.so.conf", :symlink? if OS.linux?

    if OS.ohos?
      # Linking signs the output for OHOS by default; --no-code-sign turns that off.
      (testpath/"hello.c").write <<~C
        int main(void)
        {
          return 0;
        }
      C
      system ENV.cc, "--ld-path=#{bin}/ld", "-o", "hello", "hello.c"
      assert_match ".codesign", shell_output("#{bin}/readelf -S hello")
      system ENV.cc, "--ld-path=#{bin}/ld", "-Wl,--no-code-sign", "-o", "hello-unsigned", "hello.c"
      refute_match ".codesign", shell_output("#{bin}/readelf -S hello-unsigned")
      system "./hello"
    end
  end
end
