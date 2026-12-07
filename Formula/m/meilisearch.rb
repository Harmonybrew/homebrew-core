class Meilisearch < Formula
  desc "Ultra relevant, instant and typo-tolerant full-text search API"
  homepage "https://docs.meilisearch.com/"
  url "https://github.com/meilisearch/meilisearch/archive/refs/tags/v1.60.0.tar.gz"
  sha256 "52b76a01559f6fb518c6c7f8b37699e2958559cb8fbfd029c7dfb4f8d10e13b7"
  license "MIT"

  # There can be a notable gap between when a version is tagged and a
  # corresponding release is created, so we check the "latest" release instead
  # of the Git tags.
  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "0c074de72d2d98b1d03426ba86d9718bc5ad394c22c8ea3d1313cbc23d769220"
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
