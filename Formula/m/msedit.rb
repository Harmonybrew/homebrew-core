class Msedit < Formula
  desc "Simple text editor with clickable interface"
  homepage "https://github.com/microsoft/edit"
  url "https://github.com/microsoft/edit/archive/refs/tags/v2.1.0.tar.gz"
  sha256 "fc67be6f84c0fbc864610195ed8c96f806cc47836edfd0e1205a743fc7ecbd3c"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "163576a336460383168b065a4b237b5dbb4c54aa61a4e743f6f4baf3e6e3e425"
  end

  depends_on "rust" => :build

  on_linux do
    depends_on "pkgconf" => :build
  end

  def install
    ENV["RUSTC_BOOTSTRAP"] = "1"
    system "cargo", "install", *std_cargo_args(path: "crates/edit")
  end

  test do
    output_log = testpath/"output.log"
    pid = if OS.mac?
      spawn bin/"edit", "--version", [:out, :err] => output_log.to_s
    else
      require "pty"
      PTY.spawn("#{bin}/edit --version > #{output_log}").last
    end

    sleep 1
    assert_match version.to_s, output_log.read
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
