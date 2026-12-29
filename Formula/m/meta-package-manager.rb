class MetaPackageManager < Formula
  include Language::Python::Virtualenv
  include Language::Python::Shebang

  desc "Wrapper around all package managers with a unifying CLI"
  homepage "https://kdeldycke.github.io/meta-package-manager/"
  url "https://files.pythonhosted.org/packages/d4/69/fefb9bb89dff71c3ee954d18ee684993a96118505ba1869ac2e48a17c989/meta_package_manager-8.4.0.tar.gz"
  sha256 "c05b35c00f49cf11ecd6f31b197793f14fd52ae74fd88d719d24db67850fad6f"
  license "GPL-2.0-or-later"
  head "https://github.com/kdeldycke/meta-package-manager.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4ce7a9e3b7c202a7237959be54a6a369dad2a200d3324aaaa0ae1a625cfec579"
  end

  depends_on "rust" => :build

  depends_on "certifi" => :no_linkage
  depends_on "libyaml"
  depends_on "python@3.14"
  depends_on "rpds-py" => :no_linkage

  uses_from_macos "libxml2"
  uses_from_macos "libxslt"

  pypi_packages exclude_packages: ["certifi", "rpds-py"]

  resource "bracex" do
    url "https://files.pythonhosted.org/packages/e5/26/46723beea0b22496e0f7aa45652d931ee6fcbe4b50b48b9ce5a5eeb30914/bracex-3.4.tar.gz"
    sha256 "97b698bd66691da354db9b8886070376ca7d42b104de2b520c67d251eeffbff8"
  end

  resource "click" do
    url "https://files.pythonhosted.org/packages/45/37/edbf1b0707709013c0cf2e8317e03d97ed29bf4cac709fe328904ae92a38/click-8.5.1.tar.gz"
    sha256 "9bbfada76703fd1d784b83eea012e3e8c6a001a876543ef104fa56aaaeb072b4"
  end

  resource "click-extra" do
    url "https://files.pythonhosted.org/packages/72/54/8ef81b53b1a7d507a55fc8481da01c01570fb31203fac251f85e6d775097/click_extra-10.6.1.tar.gz"
    sha256 "28588c964a29c9e03432f01556059f1321c8454b31ff9e919a6c643d016c8a5a"
  end

  resource "cloup" do
    url "https://files.pythonhosted.org/packages/2c/e0/6b2685c5db24d03c7960411fb503f0cba7d5ac66aaf479d4f386e7be8ac6/cloup-4.1.2.tar.gz"
    sha256 "2b92b9d22e023e815a2ceac6bb54a035b704d4cabd5e23333127c30a4659fe1f"
  end

  resource "extra-platforms" do
    url "https://files.pythonhosted.org/packages/f8/ef/1719c1b169761220a662ae1ec36711ae43f46283550385da6d9d8eeaa1ba/extra_platforms-15.2.0.tar.gz"
    sha256 "7c2d2898406e8d6f9df5cf67cde990e0f24b64a0b89af2940614dc5312a0d12a"
  end

  resource "tabulate" do
    url "https://files.pythonhosted.org/packages/46/58/8c37dea7bbf769b20d58e7ace7e5edfe65b849442b00ffcdd56be88697c6/tabulate-0.10.0.tar.gz"
    sha256 "e2cfde8f79420f6deeffdeda9aaec3b6bc5abce947655d17ac662b126e48a60d"
  end

  resource "tomli-w" do
    url "https://files.pythonhosted.org/packages/19/75/241269d1da26b624c0d5e110e8149093c759b7a286138f4efd61a60e75fe/tomli_w-1.2.0.tar.gz"
    sha256 "2dd14fac5a47c27be9cd4c976af5a12d87fb1f0b4512f81d69cce3b35ae25021"
  end

  resource "tomlrt" do
    url "https://files.pythonhosted.org/packages/5b/33/aa89d173c359810e50e6c302a157485b1986b037ada40812fb21e329d604/tomlrt-2.4.0.tar.gz"
    sha256 "da10c7c094a6a78aaaa2c9fd8d75879074b1850edb1b559f825dcdf70ea4de5c"
  end

  resource "wcmatch" do
    url "https://files.pythonhosted.org/packages/73/4d/175fe4afa45e3dbdfdb7fb261f46b8061233e11f0251c09a3d08f14a0cf2/wcmatch-13.0.2.tar.gz"
    sha256 "d11f6f1990fdd1e789228af4149ad7967ba9cd8a1c94a2aba9fa7d68afdb12c2"
  end

  resource "wcwidth" do
    url "https://files.pythonhosted.org/packages/26/a7/47de4acf6d05145685a9c8ac9de666af935a1cf491197e8add76d4c4f21d/wcwidth-0.9.6.tar.gz"
    sha256 "17ed780897b9dcc95eb71324425b2bc0500a6f4d4f2461db6ac4fd212daa3f3c"
  end

  def install
    rewrite_shebang detected_python_shebang, "meta_package_manager/bar_plugin.py"
    virtualenv_install_with_resources

    generate_completions_from_executable(bin/"mpm", shell_parameter_format: :click)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/mpm --version")

    # Check mpm is detecting brew and report it as a manager in a table row.
    assert_match "brew,Homebrew Formulae,✓,✓",
      shell_output("#{bin}/mpm --table-format csv --all-managers managers")
    # Check mpm is reporting itself as installed via brew in a table row.
    assert_match "meta-package-manager,,brew,#{version}", shell_output("#{bin}/mpm --table-format csv installed")
  end
end
