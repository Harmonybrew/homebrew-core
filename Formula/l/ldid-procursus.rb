class LdidProcursus < Formula
  desc "Put real or fake signatures in a Mach-O binary"
  homepage "https://github.com/ProcursusTeam/ldid"
  license "AGPL-3.0-or-later"
  compatibility_version 1
  head "https://github.com/ProcursusTeam/ldid.git", branch: "master"

  stable do
    version "2.1.5-procursus8"
    url "https://github.com/ProcursusTeam/ldid.git",
        tag:      "v2.1.5-procursus8",
        revision: "18255c55405ab1702d8677bf42018eadc76e0b87"
  end

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+-procursus\d+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "7633e695ceb935edf67085e8150682ae8f22134b1b696a7154651017f4546062"
  end

  depends_on "pkgconf" => :build
  depends_on "libplist"
  depends_on "openssl@3"

  conflicts_with "ldid", because: "ldid installs a conflicting ldid binary"

  def install
    system "make", "install", "PREFIX=#{prefix}"
    zsh_completion.install "_ldid"
  end

  test do
    (testpath/"test.xml").write <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
      <plist version="1.0">
      <dict>
      	<key>platform-application</key>
      	<true/>
      	<key>com.apple-private.security.no-container</key>
      	<true/>
      	<key>com.apple-private.skip-library-validation</key>
      	<true/>
      </dict>
      </plist>
    XML
    cp test_fixtures("mach/fat.dylib"), testpath
    system bin/"ldid", "-Stest.xml", "fat.dylib"
    assert_match (testpath/"test.xml").read, shell_output("#{bin}/ldid -arch x86_64 -e fat.dylib")
    assert_match version.to_s, shell_output("#{bin}/ldid 2>&1")
  end
end
