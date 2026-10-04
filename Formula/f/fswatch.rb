class Fswatch < Formula
  desc "Monitor a directory for changes and run a shell command"
  homepage "https://emcrisostomo.github.io/fswatch/"
  url "https://github.com/emcrisostomo/fswatch/releases/download/1.22.0/fswatch-1.22.0.tar.gz"
  sha256 "fa6e2becba0a629964b466b39c5997e72d8a6da40d82b88190aae7359065c758"
  license all_of: ["GPL-3.0-or-later", "Apache-2.0"]

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "fd82a7679e6f4b62eb234e0e0be147fb2602d650419aae9ac88317bbb26e454c"
  end

  def install
    system "./configure", *std_configure_args
    system "make", "install"
  end

  test do
    system bin/"fswatch", "-h"
  end
end
