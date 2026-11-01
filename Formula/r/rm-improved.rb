class RmImproved < Formula
  desc "Command-line deletion tool focused on safety, ergonomics, and performance"
  homepage "https://github.com/nivekuil/rip"
  url "https://github.com/nivekuil/rip/archive/refs/tags/0.13.1.tar.gz"
  sha256 "73acdc72386242dced117afae43429b6870aa176e8cc81e11350e0aaa95e6421"
  license "GPL-3.0-or-later"
  head "https://github.com/nivekuil/rip.git", branch: "master"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "b7852aeb3e9d479b7c5191e918a84d869fc27f407a9ab48ae7eed1af96dd759d"
  end

  depends_on "rust" => :build

  conflicts_with "rip2", because: "both install `rip` binaries"

  deny_network_access!

  def fetch
    # The release's `Cargo.lock` needs to be regenerated.
    system "cargo", "generate-lockfile"
    system "cargo", "fetch", *std_cargo_fetch_args
  end

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    trash = testpath/"trash"
    ENV["GRAVEYARD"] = trash

    source_file = testpath/"testfile"
    deleted_file = Pathname.new File.join(trash, source_file)
    touch source_file

    system bin/"rip", source_file
    assert_match deleted_file.to_s, shell_output("#{bin}/rip -s")
    assert_path_exists deleted_file

    system bin/"rip", "-u", deleted_file
    assert_path_exists source_file
  end
end
