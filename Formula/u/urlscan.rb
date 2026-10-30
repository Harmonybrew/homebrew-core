class Urlscan < Formula
  include Language::Python::Virtualenv

  desc "View/select the URLs in an email message or file"
  homepage "https://github.com/firecat53/urlscan"
  url "https://files.pythonhosted.org/packages/0d/e0/9e33a713d45f31f9ec5f8a8a7b3edd188a5a22cec9340be1637dbc539b08/urlscan-1.2.0.tar.gz"
  sha256 "27ffbc49a98da0f3d0a533b23e04c71784d4e10fbf2ee4e1f443ef39364fce5b"
  license "GPL-2.0-or-later"
  head "https://github.com/firecat53/urlscan.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "cf410a55878af57b0232c1bf4802bd64a5f95c15e6cb27d71577bfe24f8cbb6a"
  end

  depends_on "python@3.14"

  resource "urwid" do
    url "https://files.pythonhosted.org/packages/33/82/6f78accaac81f0f2d5cdff2c56d51e8c7635b7db78e833620b7efd7395e6/urwid-5.0.0.tar.gz"
    sha256 "4437320acf841a1636b8e601203de652428e1de33758a3bf6ba3b880387c502f"
  end

  resource "wcwidth" do
    url "https://files.pythonhosted.org/packages/ea/01/e5ac23733628a6bbb91913a765fcf55ee8070d8d991bc88fdaaf805052c7/wcwidth-0.9.4.tar.gz"
    sha256 "fd8d57d3cdfe570e3265c8fab1885c24e34ef40889c0759c0c304a19e9835954"
  end

  def install
    virtualenv_install_with_resources
  end

  test do
    output = pipe_output("#{bin}/urlscan -nc", "To:\n\nhttps://github.com/\nSome Text.\nhttps://brew.sh/")
    assert_equal "https://github.com/\nhttps://brew.sh/\n", output
  end
end
