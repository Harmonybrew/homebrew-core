class Skaffold < Formula
  desc "Easy and Repeatable Kubernetes Development"
  homepage "https://skaffold.dev/"
  url "https://github.com/GoogleContainerTools/skaffold.git",
      tag:      "v2.25.0",
      revision: "d915e113210eb7590ccbc8363aeab38053172ab3"
  license "Apache-2.0"
  head "https://github.com/GoogleContainerTools/skaffold.git", branch: "main"

  depends_on "go" => :build

  deny_network_access!

  if OS.ohos?
    # Skaffold is pure Go. Disable cgo so that the Go linker produces a static
    # binary itself instead of handing the link to OHOS's clang, whose cgo
    # static link produces an executable that crashes before reaching main.
    patch do
      file "Patches/skaffold/0001-disable-cgo-for-ohos.patch"
    end
  end

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "make"
    bin.install "out/skaffold"
    generate_completions_from_executable(bin/"skaffold", "completion")
  end

  test do
    (testpath/"Dockerfile").write "FROM scratch"
    output = shell_output("#{bin}/skaffold init --analyze").chomp
    assert_equal '{"builders":[{"name":"Docker","payload":{"path":"Dockerfile"}}]}', output
  end
end
