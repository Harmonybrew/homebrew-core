class Atac < Formula
  desc "Simple API client (Postman-like) in your terminal"
  homepage "https://github.com/Julien-cpsn/ATAC"
  url "https://github.com/Julien-cpsn/ATAC/archive/refs/tags/v0.24.0.tar.gz"
  sha256 "7d39488b1dbf30ad370c6fc033922db104aac42796188ee870adfe3e735d9d54"
  license "MIT"
  head "https://github.com/Julien-cpsn/ATAC.git", branch: "main"

  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  # aws-lc-sys (pulled in by reqwest/rustls) builds with CMake, which is not implicit on OHOS.
  depends_on "cmake" => :build if OS.ohos?
  depends_on "oniguruma"

  allow_network_access! :test

  def fetch
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    ENV["RUSTONIG_DYNAMIC_LIBONIG"] = "1"
    ENV["RUSTONIG_SYSTEM_LIBONIG"] = "1"

    if OS.ohos?
      # aws-lc-sys builds jitterentropy with -O0, but superenv appends -O2, so
      # its source rejects the build. Disable that optional entropy source and
      # use the platform CSPRNG instead.
      ENV["AWS_LC_SYS_NO_JITTER_ENTROPY"] = "1"
    end

    system "cargo", "install", *std_cargo_args

    # stdout is not supported, so install manually
    %w[bash zsh fish powershell].each do |shell|
      system bin/"atac", "completions", shell
    end
    bash_completion.install "atac.bash" => "atac"
    zsh_completion.install "_atac"
    fish_completion.install "atac.fish"
    pwsh_completion.install "_atac.ps1"

    system bin/"atac", "man"
    man1.install "atac.1"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/atac --version")

    system bin/"atac", "collection", "new", "test"
    assert_match "test", shell_output("#{bin}/atac collection list")

    system bin/"atac", "try", "-u", "https://postman-echo.com/post",
                      "-m", "POST", "--duration", "--console", "--hide-content"
  end
end
