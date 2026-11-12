class Meilisearch < Formula
  desc "Ultra relevant, instant and typo-tolerant full-text search API"
  homepage "https://docs.meilisearch.com/"
  url "https://github.com/meilisearch/meilisearch/archive/refs/tags/v1.56.2.tar.gz"
  sha256 "32d48222a896dcf78c3b3c55f6182742dc50a0f8d47d102544be5ec48b8c882d"
  license "MIT"

  # There can be a notable gap between when a version is tagged and a
  # corresponding release is created, so we check the "latest" release instead
  # of the Git tags.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "bca99dcc8ba13d9a48cb692cab4a82e800b45f1675661b30893cc3c99f2f7ae7"
  end

  depends_on "rust" => :build

  def install
    if OS.ohos?
      # OHOS musl libc does not provide the robust pthread mutex APIs used by
      # the bundled LMDB, so fall back to regular POSIX mutexes like Android.
      ENV.append "CFLAGS", "-DMDB_USE_ROBUST=0"
    end

    system "cargo", "install", *std_cargo_args(path: "crates/meilisearch")
  end

  service do
    run [opt_bin/"meilisearch", "--db-path", "#{var}/meilisearch/data.ms"]
    keep_alive false
    working_dir var
    log_path var/"log/meilisearch.log"
    error_log_path var/"log/meilisearch.log"
  end

  test do
    port = free_port
    spawn bin/"meilisearch", "--http-addr", "127.0.0.1:#{port}"
    output = shell_output("curl --silent --retry 5 --retry-connrefused 127.0.0.1:#{port}/version")
    assert_match version.to_s, output
  end
end
