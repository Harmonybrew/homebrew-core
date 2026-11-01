class Yasm < Formula
  desc "Modular BSD reimplementation of NASM"
  # Actual homepage shown below, but currently unreachable:
  # homepage "https://yasm.tortall.net/"
  homepage "https://www.tortall.net/projects/yasm/manual/html/"
  url "https://www.tortall.net/projects/yasm/releases/yasm-1.3.0.tar.gz"
  mirror "https://github.com/yasm/yasm/releases/download/v1.3.0/yasm-1.3.0.tar.gz"
  sha256 "3dce6601b495f5b3d45b59f7d2492a340ee7e84b5beca17e48f862502bd5603f"
  license all_of: [
    "BSD-2-Clause",
    "BSD-3-Clause",
    :public_domain,
    any_of: ["Artistic-1.0-Perl", "GPL-2.0-or-later", "LGPL-2.0-or-later"], # libyasm/bitvect.c
  ]

  livecheck do
    url "https://www.tortall.net/projects/yasm/releases/"
    regex(/href=["']?yasm[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "25720647a79fa5bc37ed77cd83a1aac479a74bf9aa8d3bda8d4e383097ba773d"
  end

  head do
    url "https://github.com/yasm/yasm.git", branch: "master"

    depends_on "autoconf" => :build
    depends_on "automake" => :build
    depends_on "gettext"
  end

  deny_network_access!

  if OS.ohos?
    # OpenHarmony's musl tmpfile() fails with ENOENT, and re2c's unchecked
    # NULL FILE* then aborts while generating the parser token files.
    patch do
      file "Patches/yasm/0001-ohos-re2c-tmpfile.patch"
    end
  end

  def install
    args = %W[
      --disable-debug
      --prefix=#{prefix}
      --disable-python
    ]

    # https://github.com/Homebrew/legacy-homebrew/pull/19593
    ENV.deparallelize

    system "./autogen.sh" if build.head?
    system "./configure", *args
    system "make", "install"
  end

  test do
    (testpath/"foo.s").write <<~ASM
      mov eax, 0
      mov ebx, 0
      int 0x80
    ASM
    system bin/"yasm", "foo.s"
    code = File.open("foo", "rb") { |f| f.read.unpack("C*") }
    expected = [0x66, 0xb8, 0x00, 0x00, 0x00, 0x00, 0x66, 0xbb,
                0x00, 0x00, 0x00, 0x00, 0xcd, 0x80]
    assert_equal expected, code

    if OS.mac?
      (testpath/"test.asm").write <<~ASM
        global start
        section .text
        start:
            mov     rax, 0x2000004 ; write
            mov     rdi, 1 ; stdout
            mov     rsi, qword msg
            mov     rdx, msg.len
            syscall
            mov     rax, 0x2000001 ; exit
            mov     rdi, 0
            syscall
        section .data
        msg:    db      "Hello, world!", 10
        .len:   equ     $ - msg
      ASM
      system bin/"yasm", "-f", "macho64", "test.asm"
      system "/usr/bin/ld", "-macosx_version_min", "10.8.0", "-static", "-o", "test", "test.o"
      assert_match "Mach-O 64-bit object x86_64", shell_output("file test.o")
      assert_match "Mach-O 64-bit executable x86_64", shell_output("file test")
    else
      (testpath/"test.asm").write <<~ASM
        global _start
        section .text
        _start:
            mov     rax, 1
            mov     rdi, 1
            mov     rsi, msg
            mov     rdx, msg.len
            syscall
            mov     rax, 60
            mov     rdi, 0
            syscall
        section .data
        msg:    db      "Hello, world!", 10
        .len:   equ     $ - msg
      ASM
      system bin/"yasm", "-f", "elf64", "test.asm"
      system "/usr/bin/ld", "-static", "-o", "test", "test.o" if Hardware::CPU.intel?
    end
    assert_equal "Hello, world!\n", shell_output("./test") if Hardware::CPU.intel?
  end
end
