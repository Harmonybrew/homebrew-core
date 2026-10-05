class RonnNg < Formula
  desc "Build man pages from Markdown"
  homepage "https://github.com/apjanke/ronn-ng"
  url "https://github.com/apjanke/ronn-ng/archive/refs/tags/v0.10.1.tar.gz"
  sha256 "180f18015ce01be1d10c24e13414134363d56f9efb741fda460358bb67d96684"
  license "MIT"
  revision 3

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "89fdb0430aa540a34369ec8be35cdcdd37c6a09bb0b83a5176709e97bde444af"
  end

  depends_on "ruby"
  depends_on "xz"

  # Upstream's bundler build links nokogiri against the system libxml2/libxslt.
  # OHOS keeps the legacy `gem install` path, which vendors its own libraries,
  # so these must not enter the OHOS dependency set.
  uses_from_macos "libxml2" unless OS.ohos?
  uses_from_macos "libxslt" unless OS.ohos?

  on_linux do
    depends_on "pkgconf" => :build unless OS.ohos?
    depends_on "zlib-ng-compat"
  end

  conflicts_with "ronn", because: "both install `ronn` binaries"

  # Upstream prefetches the gem bundle in `fetch` and builds offline. The OHOS
  # branch below still resolves gems over the network, so it must stay allowed.
  deny_network_access! unless OS.ohos?

  unless OS.ohos?
    def fetch
      ENV["BUNDLE_PATH"] = ".bundle"

      system "bundle", "cache", "--no-install"
    end
  end

  def install
    ENV["GEM_HOME"] = libexec

    if OS.ohos?
      # OHOS keeps the previous install flow: pre-install the pinned mustache
      # so `gem install ronn-ng` resolves 1.1.2 instead of the broken 1.1.3.
      system "gem", "build", "ronn-ng.gemspec"
      # Pin mustache up front: 1.1.3 breaks HTML generation (undefined method
      # `strip' for Array in template.rb); 1.1.2 is the known-good version.
      system "gem", "install", "mustache", "-v", "1.1.2", "--no-document"
      system "gem", "install", "ronn-ng-#{version}.gem"
    else
      system "bundle", "config", "set", "build.nokogiri", "--use-system-libraries"
      system "bundle", "install", "--local"
      system "gem", "build", "#{name}.gemspec"
      system "gem", "install", "--ignore-dependencies", "#{name}-#{version}.gem"
    end

    bin.install libexec/"bin/ronn"
    bin.env_script_all_files(libexec/"bin", GEM_HOME: ENV["GEM_HOME"])

    bash_completion.install "completion/bash/ronn"
    zsh_completion.install "completion/zsh/_ronn"
    man1.install Dir["man/*.1"]
    man7.install Dir["man/*.7"]
  end

  test do
    (testpath/"test.ronn").write <<~MARKDOWN
      helloworld
      ==========

      Hello, world!
    MARKDOWN

    assert_match "Hello, world", shell_output("#{bin}/ronn --roff --pipe test.ronn")
  end
end
