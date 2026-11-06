class OsinfoDb < Formula
  desc "Osinfo database of operating systems for virtualization provisioning tools"
  homepage "https://libosinfo.org/"
  url "https://gitlab.com/libosinfo/osinfo-db/-/releases/v20260812/downloads/osinfo-db-20260812.tar.xz", using: :nounzip
  sha256 "f13ed6e1e480b5266d39cad7f0010febdf0265dfc45579de2fb34543bc6b35de"
  license "GPL-2.0-or-later"

  livecheck do
    url "https://gitlab.com/libosinfo/osinfo-db.git"
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "22d3260fc4fc434d98ab112a4277456b89ce745634f895f3ac297472c4c12172"
  end

  depends_on "osinfo-db-tools" => [:build, :test]

  def install
    system "osinfo-db-import", "--dir=#{share}/osinfo", "osinfo-db-#{version}.tar.xz"
  end

  test do
    system "osinfo-db-validate", "--system"
  end
end
