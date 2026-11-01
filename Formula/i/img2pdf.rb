class Img2pdf < Formula
  include Language::Python::Virtualenv

  desc "Convert images to PDF via direct JPEG inclusion"
  homepage "https://gitlab.mister-muffin.de/josch/img2pdf"
  url "https://files.pythonhosted.org/packages/8e/97/ca44c467131b93fda82d2a2f21b738c8bcf63b5259e3b8250e928b8dd52a/img2pdf-0.6.3.tar.gz"
  sha256 "219518020f5bd242bdc46493941ea3f756f664c2e86f2454721e74353f58cd95"
  license "LGPL-3.0-or-later"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "bf6ffa2ccbbf287507e26dcd51c945b996fa8639890ea5803fe3119a2ef5b610"
  end

  depends_on "pillow" => :no_linkage
  depends_on "python@3.15"
  depends_on "qpdf"

  uses_from_macos "libxml2", since: :ventura
  uses_from_macos "libxslt"

  pypi_packages exclude_packages: "pillow"

  if OS.ohos?
    # pikepdf is built from source here. Use Homebrew's CMake/Ninja and
    # pre-installed backends instead of letting pip build CMake/Ninja sdists,
    # which fails because OHOS lacks the expected iconv setup.
    depends_on "cmake" => :build
    depends_on "ninja" => :build

    resource "nanobind" do
      url "https://files.pythonhosted.org/packages/c7/1f/e28fae715401e8f57400e72aeaff4fde12046d31828164f34f61f0816da8/nanobind-3.1.0.tar.gz"
      sha256 "6661e3dc1434d78781ccf7913442d90361dab395c3424efadb63bbb6ddea7ea3"
    end

    resource "pathspec" do
      url "https://files.pythonhosted.org/packages/5a/82/42f767fc1c1143d6fd36efb827202a2d997a375e160a71eb2888a925aac1/pathspec-1.1.1.tar.gz"
      sha256 "17db5ecd524104a120e173814c90367a96a98d07c45b2e10c2f3919fff91bf5a"
    end

    resource "scikit-build-core" do
      url "https://files.pythonhosted.org/packages/b2/1a/8c00b19c0a1e7acf890676af2efa430339d38e59fa9437f2aab8517af3f4/scikit_build_core-1.1.1.tar.gz"
      sha256 "e347a59193c878ac56a363e57506938652a6dd8c965790cb1cbc6bc7e8d5abad"
    end
  end

  resource "lxml" do
    url "https://files.pythonhosted.org/packages/23/ad/28ecd7cb894d172f3c9c80a075eeeb2017ac62e3632cee05a5f9493547eb/lxml-6.1.3.tar.gz"
    sha256 "45222d94ddd511536f3b2f7d9deae3b2339b4ce0f075f1ca25703b07cad9dd21"
  end

  resource "packaging" do
    url "https://files.pythonhosted.org/packages/7d/fa/3944b40b07da9ce895c0e6303a5ab7d53da063554f534556b134a54d6093/packaging-26.3.tar.gz"
    sha256 "94edc256424af38762eb31306eed28beb9f0efc50a8837492c9d6fd6004aed79"
  end

  resource "pikepdf" do
    url "https://files.pythonhosted.org/packages/32/80/0fb229f1d4772f102af425975b302c9de1b177b3e191ed7f7ffe24a02e98/pikepdf-10.16.0.tar.gz"
    sha256 "d9541429f079f7838f2856fea5c2ad165885693cdb36894e73d40d1b845d2e11"
  end

  def install
    if OS.ohos?
      # nanobind headers use stderr/fprintf without including <cstdio>, which
      # OHOS libc++ does not provide transitively.
      ENV.append "CXXFLAGS", "-include cstdio"

      venv = virtualenv_create(libexec, "python3.15")
      venv.pip_install resource("packaging")
      venv.pip_install resource("pathspec")
      venv.pip_install resource("scikit-build-core")
      venv.pip_install resource("nanobind"), build_isolation: false
      venv.pip_install resource("lxml")
      venv.pip_install resource("pikepdf"), build_isolation: false
      venv.pip_install_and_link buildpath
    else
      virtualenv_install_with_resources
    end
  end

  test do
    system bin/"img2pdf", test_fixtures("test.png"), test_fixtures("test.jpg"),
                             test_fixtures("test.tiff"), "--pagesize", "A4", "-o", "test.pdf"
    assert_path_exists testpath/"test.pdf"
  end
end
