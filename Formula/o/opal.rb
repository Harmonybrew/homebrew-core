class Opal < Formula
  desc "Ruby to JavaScript transpiler"
  homepage "https://opalrb.com/"
  url "https://github.com/opal/opal.git",
      tag:      "v1.8.3",
      revision: "54a8bbbf582458b66ab3b52e68bbf2b73281751a"
  license "MIT"
  head "https://github.com/opal/opal.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "d1775a3c8da429df15706e3cf8a319aa0a79e21a94f4453df817ba31ca69b58a"
  end

  depends_on "quickjs" => :test

  # Upstream now depends on the ruby formula on every platform; on OHOS
  # `uses_from_macos "ruby"` already resolved to the same "ruby" dependency,
  # so this keeps the OHOS dependency set unchanged.
  depends_on "ruby"

  # Upstream vendors opal's runtime gems as resources so the install is hermetic.
  # Harmonybrew keeps the original OHOS build (which has no resources), so only
  # declare them off OHOS to keep the OHOS evaluation/build unchanged.
  unless OS.ohos?
    # List with `gem install --explain opal --platform ruby -v #{version}`
    resource "racc" do
      url "https://rubygems.org/gems/racc-1.8.1.gem"
      sha256 "4a7f6929691dbec8b5209a0b373bc2614882b55fc5d2e447a21aaa691303d62f"
    end

    resource "ast" do
      url "https://rubygems.org/gems/ast-2.4.3.gem"
      sha256 "954615157c1d6a382bc27d690d973195e79db7f55e9765ac7c481c60bdb4d383"
    end

    resource "parser" do
      url "https://rubygems.org/gems/parser-3.3.11.1.gem"
      sha256 "d17ace7aabe3e72c3cc94043714be27cc6f852f104d81aa284c2281aecc65d54"
    end

    resource "base64" do
      url "https://rubygems.org/gems/base64-0.3.0.gem"
      sha256 "27337aeabad6ffae05c265c450490628ef3ebd4b67be58257393227588f5a97b"
    end
  end

  def install
    ENV["GEM_HOME"] = libexec

    if OS.ohos?
      # Harmonybrew: keep the original OHOS install sequence (and the existing
      # arm64_ohos bottle) unchanged; upstream installs the vendored gems above.
      system "gem", "build", "#{name}.gemspec"
      system "gem", "install", "#{name}-#{version}.gem"
    else
      resources.each do |r|
        system "gem", "install", r.cached_download, "--ignore-dependencies", "--no-document", "--install-dir", libexec
      end

      system "gem", "build", "#{name}.gemspec"
      system "gem", "install", "--ignore-dependencies", "#{name}-#{version}.gem"
    end

    %w[opal opal-build opal-repl].each do |program|
      bin.install libexec/"bin/#{program}"
    end
    bin.env_script_all_files(libexec/"bin", GEM_HOME: ENV["GEM_HOME"])
  end

  test do
    (testpath/"test.rb").write "puts 'Hello world!'"
    assert_equal "Hello world!", shell_output("#{bin}/opal --runner quickjs test.rb").strip

    system bin/"opal", "--compile", "test.rb", "--output", "test.js"
    assert_equal "Hello world!", shell_output("#{formula_opt_bin("quickjs")}/qjs test.js").strip
  end
end
