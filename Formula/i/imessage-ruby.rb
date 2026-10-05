class ImessageRuby < Formula
  desc "Command-line tool to send text and attachment in Message.app"
  homepage "https://github.com/linjunpop/imessage"
  url "https://github.com/linjunpop/imessage/archive/refs/tags/v0.4.0.tar.gz"
  sha256 "09031e60548f34f05e07faeb0e26b002aeb655488d152dd811021fba8d850162"
  license "MIT"
  head "https://github.com/linjunpop/imessage.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "3da467a49e6fcd0ec8e26e7414430b5c377d44785382d90874c77a077125dda7"
  end

  # OHOS keeps the pre-change `uses_from_macos "ruby"` so the OHOS dependency object
  # type (`UsesFromMacOSDependency`) stays byte-for-byte unchanged; upstream now uses
  # brew's Ruby and is macOS-only.
  uses_from_macos "ruby" if OS.ohos?
  depends_on :macos unless OS.ohos? # uses Message.app
  depends_on "ruby" unless OS.ohos?

  def install
    ENV["GEM_HOME"] = libexec

    system "gem", "build", "imessage.gemspec", "-o", "imessage-#{version}.gem"
    system "gem", "install", "--ignore-dependencies", "--no-document", "imessage-#{version}.gem"

    bin.install libexec/"bin/imessage"
    bin.env_script_all_files(libexec/"bin", GEM_HOME: ENV["GEM_HOME"])
  end

  test do
    assert_match "imessage v#{version}", shell_output("#{bin}/imessage --version")
  end
end
