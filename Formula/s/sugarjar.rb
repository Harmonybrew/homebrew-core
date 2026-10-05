class Sugarjar < Formula
  desc "Helper utility for a better Git/GitHub experience"
  homepage "https://github.com/jaymzh/sugarjar/"
  url "https://github.com/jaymzh/sugarjar/archive/refs/tags/v4.0.0.tar.gz"
  sha256 "1b698e12a0dc641046669ca87ca71c80fd96520c4cb6d350287a0d44df0df86d"
  license "Apache-2.0"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "75536e0f42fcc1d017a1cf86f63e0ab43909505d0cde350184d9d17c5d250c7e"
  end

  depends_on "gh"
  # Harmonybrew: OHOS builds keep the original dependency set (gh/ruby) so the
  # evaluated dependencies and the existing arm64_ohos bottle stay unchanged;
  # upstream also depends on glab.
  depends_on "glab" unless OS.ohos?
  depends_on "ruby"

  uses_from_macos "libffi"

  def install
    ENV["BUNDLE_FORCE_RUBY_PLATFORM"] = "1"
    ENV["BUNDLE_VERSION"] = "system" # Avoid installing Bundler into the keg
    ENV["BUNDLE_WITHOUT"] = "development test"
    ENV["GEM_HOME"] = libexec

    system "bundle", "install"
    system "gem", "build", "#{name}.gemspec"
    # Harmonybrew: keep the OHOS install command unchanged so the existing
    # bottle stays valid; upstream skips gem dependency resolution here.
    if OS.ohos?
      system "gem", "install", "#{name}-#{version}.gem"
    else
      system "gem", "install", "--ignore-dependencies", "#{name}-#{version}.gem"
    end

    bin.install libexec/"bin/sj"
    bin.env_script_all_files(libexec/"bin", GEM_HOME: ENV["GEM_HOME"])
    bash_completion.install "extras/sugarjar_completion.bash" => "sj"

    # Remove mkmf.log files to avoid shims references
    rm libexec.glob("extensions/*/*/*/mkmf.log")
  end

  test do
    output = shell_output("#{bin}/sj lint", 1)
    assert_match "sugarjar must be run from inside a git repo", output
    output = shell_output("#{bin}/sj bclean", 1)
    assert_match "sugarjar must be run from inside a git repo", output
  end
end
