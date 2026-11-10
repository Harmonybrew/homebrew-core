class Dune < Formula
  desc "Composable build system for OCaml"
  homepage "https://dune.build/"
  url "https://github.com/ocaml/dune/releases/download/3.24.2/dune-3.24.2.tbz"
  sha256 "472798691b0216daf538709f0f4703b3617ef24ad0866c9096068baaba4d762a"
  license "MIT"
  head "https://github.com/ocaml/dune.git", branch: "main"

  depends_on "bzip2" => :build
  depends_on "ocaml" => [:build, :test]

  if OS.ohos?
    # OpenHarmony's musl libc has no pthread cancellation or robust
    # process-shared mutex support. Avoid both in the vendored C stubs.
    patch do
      file "Patches/dune/0001-ohos-musl-missing-apis.patch"
    end
  end

  def install
    system "make", "release"
    system "make", "PREFIX=#{prefix}", "install"
    share.install prefix/"man"
    elisp.install Dir[share/"emacs/site-lisp/*"]
  end

  test do
    contents = "bar"
    target_fname = "foo.txt"
    (testpath/"dune").write("(rule (with-stdout-to #{target_fname} (echo #{contents})))")
    system bin/"dune", "build", "foo.txt", "--root", "."
    output = File.read(testpath/"_build/default/#{target_fname}")
    assert_match contents, output
  end
end
