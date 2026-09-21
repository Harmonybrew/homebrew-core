class Clojurescript < Formula
  desc "Clojure to JS compiler"
  homepage "https://github.com/clojure/clojurescript"
  url "https://github.com/clojure/clojurescript/releases/download/r1.12.145/cljs.jar"
  sha256 "fe33197a3e0e8ca9d2c52c3b4413f216ca309a0d67b4cdffe919c236c7f19f0a"
  license "EPL-1.0"
  head "https://github.com/clojure/clojurescript.git", branch: "master"

  livecheck do
    url :stable
    regex(/r?(\d+(?:\.\d+)+)/i)
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "253bead4fee0103d67168783b2a7d837967c3d8dbc6791b35fcec78875b11f2f"
  end

  depends_on "node" => :test
  depends_on "openjdk"

  def install
    libexec.install "cljs.jar"

    # 1.12.145 packages `cljs.jar` with `Main-Class: clojure.main`, so the
    # generic `bin.write_jar_script` wrapper (`java -jar cljs.jar ...`) no
    # longer reaches the ClojureScript CLI. Launch `cljs.main` explicitly.
    (bin/"cljsc").write <<~EOS
      #!/bin/sh
      export JAVA_HOME="#{Language::Java.overridable_java_home_env[:JAVA_HOME]}"
      exec "${JAVA_HOME}/bin/java" -cp "#{libexec}/cljs.jar" cljs.main "$@"
    EOS
  end

  def caveats
    <<~EOS
      This formula is useful if you need to use the ClojureScript compiler directly.
      For a more integrated workflow use Leiningen, Boot, or Maven.
    EOS
  end

  test do
    (testpath/"hello.cljs").write <<~CLOJURE
      (ns hello)
      (println "Hello world!")
    CLOJURE

    assert_equal "Hello world!\n", shell_output("#{bin}/cljsc --target node #{testpath}/hello.cljs")
  end
end
