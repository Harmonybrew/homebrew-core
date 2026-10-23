class OhosSdkToolchains < Formula
  desc "OpenHarmony SDK toolchains component (hdc, restool and signing tools)"
  homepage "https://atomgit.com/openharmony"
  url "https://repo.huaweicloud.com/openharmony/os/7.0-Release/ohos-sdk-windows_linux-public_20260829.tar.gz"
  version "26.0.0.38"
  sha256 "6bf6ae1efe8de0e8bd15ddbd7fac58bcb54d9620262a541b9b219439317a4c42"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "206c907c2ec8a6c0b9d4c4d6ea70c3fa62298fa8bface11eda856479ba609ee9"
  end

  # This formula installs a single package of the official SDK, `ohos-sdk`
  # depends on all of them and stays the only formula exposing the SDK command
  # line tools. This keg is never linked: consume it through its `opt_prefix`.
  keg_only "it is a component of `ohos-sdk`"

  depends_on "unzip" => :build

  def install
    cd "ohos-sdk/ohos" do
      Dir.glob("toolchains-*.zip").each do |zip_file|
        system "unzip", "-q", zip_file
      end
    end

    # This formula packages one component of the SDK, so the content of the
    # `toolchains` directory lands at the root of the keg: the prefix of this
    # formula is the SDK `toolchains` directory.
    prefix.install (buildpath/"ohos-sdk/ohos/toolchains").children
  end

  test do
    assert_path_exists prefix/"hdc"
    assert_path_exists prefix/"ark_disasm"
    assert_path_exists prefix/"lib/binary-sign-tool"

    assert_match "RestoolV2", shell_output("#{prefix}/restool --version")
  end
end
