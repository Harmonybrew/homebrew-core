class Luacheck < Formula
  desc "Tool for linting and static analysis of Lua code"
  homepage "https://luacheck.readthedocs.io/"
  license "MIT"
  head "https://github.com/lunarmodules/luacheck.git", branch: "master"

  stable do
    url "https://github.com/lunarmodules/luacheck/archive/refs/tags/v1.2.0.tar.gz"
    sha256 "8efe62a7da4fdb32c0c22ec1f7c9306cbc397d7d40493c29988221a059636e25"

    # Backport fix for Lua 5.5
    patch do
      url "https://github.com/lunarmodules/luacheck/commit/eea104d82fa66f27df2a7d900b3c271a6ca122ac.patch?full_index=1"
      sha256 "94428b33a30a6695b6fed1aee7d065c7a5219165ea645a68d106e3dd375274af"
      type :backport
      resolves "https://github.com/lunarmodules/luacheck/pull/136"
    end
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "c25502ae9e360fa96b21ddf199800c20812b000e0d289d5693b6c832eda45c6c"
  end

  depends_on "luarocks" => :build
  depends_on "lua"

  uses_from_macos "unzip" => :build

  def install
    system "luarocks", "make", "--tree=#{libexec}", "--local", "--lua-dir=#{formula_opt_prefix("lua")}"
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    test_foo = testpath/"foo.lua"
    test_foo.write <<~LUA
      local a = 1
      local b = 2
      local c = a + b
    LUA
    assert_match "unused variable \e[0m\e[1mc\e[0m\n\n",
      shell_output("#{bin}/luacheck #{test_foo}", 1)

    test_bar = testpath/"bar.lua"
    test_bar.write <<~LUA
      local a = 1
      print("a is", a)
    LUA
    assert_match "\e[0m\e[0m\e[1m0\e[0m errors in 1 file",
      shell_output("#{bin}/luacheck #{test_bar}")

    assert_match version.to_s, shell_output("#{bin}/luacheck --version")
  end
end
