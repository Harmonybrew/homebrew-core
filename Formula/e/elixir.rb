class Elixir < Formula
  desc "Functional metaprogramming aware language built on Erlang VM"
  homepage "https://elixir-lang.org/"
  url "https://github.com/elixir-lang/elixir/archive/refs/tags/v1.20.5.tar.gz"
  sha256 "3d99f2e129418800817e0e5a3ce4812c34537a32d50e37578189e90c79de7062"
  license "Apache-2.0"
  compatibility_version 6
  head "https://github.com/elixir-lang/elixir.git", branch: "main"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "232f5afb279984f420a70f416bf5390cbab84356abdd167563d5d004ebb19305"
  end

  depends_on "erlang"

  deny_network_access!

  def install
    # Set `Q=` for verbose `make` output
    system "make", "Q=", "PREFIX=#{prefix}", "install"
  end

  test do
    assert_match(%r{(compiled with Erlang/OTP \d+)}, shell_output("#{bin}/elixir -v"))
  end
end
