class Meilisearch < Formula
  desc "Ultra relevant, instant and typo-tolerant full-text search API"
  homepage "https://docs.meilisearch.com/"
  url "https://github.com/meilisearch/meilisearch/archive/refs/tags/v1.60.1.tar.gz"
  sha256 "fa241ec8da9530a0e76173ef7b7f69f721d9025d82ee091422f65997a47e25ce"
  license "MIT"
  head "https://github.com/meilisearch/meilisearch.git", branch: "main"

  # There can be a notable gap between when a version is tagged and a
  # corresponding release is created, so we check the "latest" release instead
  # of the Git tags.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "01977151a74d7d34f9fb3478d1629f7c73d4d1c4029bd7872c0f67a06de7e97f"
  end

  depends_on "rust" => :build
  # muslext supplies pthread_setaffinity_np, which musl libc does not declare.
  depends_on "muslext" if OS.ohos?

  # `:build` phase needs network access because of `lindera-ko-dic` crate
  deny_network_access! :postinstall

  def install
    if OS.ohos?
      # OHOS musl libc does not provide the robust pthread mutex APIs used by
      # the bundled LMDB, so fall back to regular POSIX mutexes like Android.
      ENV.append "CFLAGS", "-DMDB_USE_ROBUST=0"
      # candle-core calls pthread_setaffinity_np when pinning its rayon workers.
      ENV.append "RUSTFLAGS", "-C link-arg=-Wl,--no-as-needed -C link-arg=-lmuslext"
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
