class OhosSdkPreviewer < Formula
  desc "OpenHarmony SDK previewer component"
  homepage "https://atomgit.com/openharmony"
  url "https://repo.huaweicloud.com/openharmony/os/7.0-Release/ohos-sdk-windows_linux-public_20260829.tar.gz"
  version "26.0.0.38"
  sha256 "6bf6ae1efe8de0e8bd15ddbd7fac58bcb54d9620262a541b9b219439317a4c42"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "5ed4a78edba86203c6a5e2651cf096cf2d1cbddfe7da7eba1f840b3cc69ddf51"
  end

  # This formula installs a single package of the official SDK, `ohos-sdk`
  # depends on all of them and stays the only formula exposing the SDK command
  # line tools. This keg is never linked: consume it through its `opt_prefix`.
  keg_only "it is a component of `ohos-sdk`"

  depends_on "unzip" => :build

  def install
    cd "ohos-sdk/ohos" do
      Dir.glob("previewer-*.zip").each do |zip_file|
        system "unzip", "-q", zip_file
      end
    end

    # This formula packages one component of the SDK, so the content of the
    # `previewer` directory lands at the root of the keg: the prefix of this
    # formula is the SDK `previewer` directory.
    prefix.install (buildpath/"ohos-sdk/ohos/previewer").children
  end

  test do
    assert_path_exists prefix/"oh-uni-package.json"
  end
end
