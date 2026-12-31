class Fselect < Formula
  desc "Find files with SQL-like queries"
  homepage "https://fselect.rocks"
  url "https://github.com/jhspetersson/fselect/archive/refs/tags/0.10.5.tar.gz"
  sha256 "6bce95ce28acbba074c36911d176c0a38b6799010653afa1abc35084bad642b0"
  license any_of: ["Apache-2.0", "MIT"]
  revision 1

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "03e6ed98f61a6b5403b316f508929e17a569fb909105c51188f6acb283c80e31"
  end

  depends_on "cmake" => :build # for libz-ng-sys
  depends_on "pkgconf" => :build
  depends_on "rust" => :build

  depends_on "libgit2"

  uses_from_macos "bzip2"

  # Support libgit2 2.0
  patch do
    url "https://github.com/jhspetersson/fselect/commit/b3f7834deb61eec92a811a9ff73646097df467d9.patch?full_index=1"
    sha256 "97a161275b44198f8c76640e41da67f3b884e6761770d8fdb89c1d7509086504"
    type :unofficial
    resolves "https://github.com/jhspetersson/fselect/pull/188"
  end

  def install
    ENV["LIBGIT2_NO_VENDOR"] = "1"

    system "cargo", "install", *std_cargo_args
  end

  test do
    require "utils/linkage"

    touch testpath/"test.txt"
    cmd = "#{bin}/fselect name from . where name = '*.txt'"
    assert_match "test.txt", shell_output(cmd).chomp

    linked_libraries = [
      formula_opt_lib("libgit2")/shared_library("libgit2"),
    ]
    linked_libraries.each do |library|
      assert Utils.binary_linked_to_library?(bin/"fselect", library),
             "No linkage with #{library.basename}! Cargo is likely using a vendored version."
    end
  end
end
