class Ttdl < Formula
  desc "Terminal Todo List Manager"
  homepage "https://github.com/VladimirMarkelov/ttdl"
  url "https://github.com/VladimirMarkelov/ttdl/archive/refs/tags/v6.2.3.tar.gz"
  sha256 "ca416e2bb76e4770e9d89a8dfffde723a5b0be78f70cf746e0a7ab368d933f89"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "792fca3b886dc085d564af654e53245cf9cb488675edf3915af16d09f956337d"
  end

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args
  end

  test do
    assert_match "Added todo", shell_output("#{bin}/ttdl 'add readme due:tomorrow'")
    assert_path_exists testpath/"todo.txt"
    assert_match "add readme", shell_output("#{bin}/ttdl list")
  end
end
