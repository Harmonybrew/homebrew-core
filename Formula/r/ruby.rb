class Ruby < Formula
  desc "Powerful, clean, object-oriented scripting language"
  homepage "https://www.ruby-lang.org/"
  license "Ruby"
  revision 1
  compatibility_version 1

  stable do
    # TODO: enable default_user_install when updating to Ruby 4.1
    url "https://cache.ruby-lang.org/pub/ruby/4.0/ruby-4.0.10.tar.gz"
    sha256 "b53eef3371fa5d3e3b74340edcd015f06d5d8853968d4e539a5264fce41ed9f1"

    # Should be updated only when Ruby is updated (if an update is available).
    # The exception is Rubygem security fixes, which mandate updating this
    # formula & the versioned equivalents and bumping the revisions.
    resource "rubygems" do
      url "https://rubygems.org/rubygems/rubygems-4.1.0.tgz"
      sha256 "d0483e63c81c1f9c9c236ed4ec1bb0efd196e9aae858cdf4d309a0da51a82a2b"

      livecheck do
        url "https://rubygems.org/pages/download"
        regex(/href=.*?rubygems[._-]v?(\d+(?:\.\d+)+)\.t/i)
      end
    end
  end

  livecheck do
    url "https://www.ruby-lang.org/en/downloads/releases/"
    regex(/href=.*?ruby[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "016199167a1833420b7dd0418576502f81ca9cdd8033df584e4eed33995969f9"
  end

  head do
    url "https://github.com/ruby/ruby.git", branch: "master"

    # OHOS builds declare autoconf unconditionally below.
    depends_on "autoconf" => :build unless OS.ohos?
  end

  # OHOS: the tap patch below rewrites configure.ac, so stable builds must
  # regenerate configure and therefore need autoconf as well.
  depends_on "autoconf" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "rust" => :build
  depends_on "libyaml"
  depends_on "openssl@4"

  uses_from_macos "libffi"
  uses_from_macos "libxcrypt"

  on_linux do
    depends_on "zlib-ng-compat"
  end

  # OHOS: teach configure to recognise the OpenHarmony target OS.
  if OS.ohos?
    patch do
      file "Patches/ruby/0001-add-target-os.patch"
    end
  end

  # OHOS: Ruby's dir.c retries EINTR for read(2)/write(2) but not for any of the
  # directory syscalls it uses, so a SIGCHLD delivered while hmdfs is serving a
  # directory request fails the whole Dir operation with Errno::EINTR.
  # Covers opendir(3), readdir(3)/getdents64(2), fdopendir(3) and the glob
  # opener (openat(2)).
  # https://atomgit.com/Harmonybrew/homebrew-core/issues/45
  if OS.ohos?
    patch do
      file "Patches/ruby/0002-dir-retry-eintr.patch"
    end
  end

  # OHOS: the file syscalls Ruby does not retry — statx(2)/stat(2)/fstat(2)/
  # lstat(2), symlink(2), link(2), rename(2), unlink(2), chmod(2), utimensat(2)/
  # lutimes(2)/utimes(2) and readlink(2) — can all return EINTR on hmdfs, which
  # makes File.stat, File.symlink/`brew link`, File.rename and friends fail at
  # random.
  # https://atomgit.com/Harmonybrew/brew/issues/10
  # https://atomgit.com/Harmonybrew/homebrew-core/issues/45
  if OS.ohos?
    patch do
      file "Patches/ruby/0003-file-retry-eintr.patch"
    end
  end

  # TODO: remove when enabling default_user_install
  link_overwrite "bin/bundle", "bin/bundler"

  # Test installs gems from rubygems.org
  allow_network_access! :test

  def determine_api_version
    Utils.safe_popen_read(bin/"ruby", "-e", "print Gem.ruby_api_version")
  end

  def api_version
    if head?
      if latest_head_prefix
        determine_api_version
      else
        # Best effort guess
        "#{stable.version.major.to_i}.#{stable.version.minor.to_i + 1}.0+0"
      end
    else
      "#{version.major.to_i}.#{version.minor.to_i}.0"
    end
  end

  def rubygems_bindir
    HOMEBREW_PREFIX/"lib/ruby/gems/#{api_version}/bin"
  end

  def versioned_opt_prefix
    opt_prefix.dirname/"ruby@#{version.major_minor}"
  end

  def install
    paths = %w[libyaml openssl@4].map { |f| formula_opt_prefix(f) }
    # Add versioned Ruby RPATH so user-installed gems can work when user is switched to versioned Ruby
    paths << versioned_opt_prefix if OS.linux? && !versioned_formula?

    args = %W[
      --prefix=#{prefix}
      --enable-shared
      --disable-silent-rules
      --with-sitedir=#{HOMEBREW_PREFIX}/lib/ruby/site_ruby
      --with-vendordir=#{HOMEBREW_PREFIX}/lib/ruby/vendor_ruby
      --with-opt-dir=#{paths.join(":")}
      --without-gmp
    ]
    args << "--with-baseruby=#{RbConfig.ruby}" if build.head?
    args << "--disable-dtrace" if OS.mac? && !MacOS::CLT.installed?

    # OHOS: platform must be `aarch64-linux-ohos`; the host triplet's OS field
    # otherwise carries the libc (`aarch64-linux-musl-ohos`).
    args << "--host=aarch64-linux" if OS.ohos?

    # Disable sigaltstack on OHOS (aarch64/musl) to prevent segmentation faults.
    # Ruby's conservative GC scans the stack. On OHOS musl, malloc-allocated
    # signal stacks only guarantee 8-byte alignment, whereas AArch64 signal
    # frames (ucontext_t) require strict 16-byte alignment. This mismatch
    # causes the GC to misinterpret non-pointer data as valid pointers, leading
    # to a segmentation fault. Using the main thread stack (typically 8MB)
    # avoids this alignment issue entirely.
    args << "ac_cv_func_sigaltstack=no" if OS.ohos?

    # Avoid stdckdint.h on macOS 15 as it's not available in Xcode 16.0-16.2,
    # and if the build system picks it up it'll use it for runtime builds too.
    args << "ac_cv_header_stdckdint_h=no" if OS.mac? && MacOS.version == :sequoia

    # Ruby has been configured to look in the HOMEBREW_PREFIX for the
    # sitedir and vendordir directories; however we don't actually want to create
    # them during the install.
    #
    # These directories are empty on install; sitedir is used for non-rubygems
    # third party libraries, and vendordir is used for packager-provided libraries.
    inreplace "tool/rbinstall.rb" do |s|
      s.gsub! 'prepare "extension scripts", sitelibdir', ""
      s.gsub! 'prepare "extension scripts", vendorlibdir', ""
      s.gsub! 'prepare "extension objects", sitearchlibdir', ""
      s.gsub! 'prepare "extension objects", vendorarchlibdir', ""
    end

    system "./autogen.sh" if build.head?
    # Regenerate configure: the OHOS patches modify configure.ac and the
    # shipped configure is generated from it.
    system "autoconf" if OS.ohos?
    system "./configure", *args
    system "make"
    system "make", "install"

    # A newer version of ruby-mode.el is shipped with Emacs
    elisp.install Dir["misc/*.el"].reject { |f| f == "misc/ruby-mode.el" }

    if build.stable? # Use bundled RubyGems for --HEAD (will be newer)
      if OS.ohos?
        # OHOS-only workaround: enc/ext .so RUNPATHs embed the build dir, and
        # OHOS's linker loads that libruby copy ("linked to incompatible"),
        # leaving ruby with no encodings. Remove once ruby stops embedding
        # the build dir in those RUNPATHs.
        rm Dir[buildpath/"libruby.so*"]
      end

      # This is easier than trying to keep both current & versioned Ruby
      # formulae repeatedly updated with Rubygem patches.
      resource("rubygems").stage do
        ENV.prepend_path "PATH", bin

        system bin/"ruby", "setup.rb", "--prefix=#{buildpath}/vendor_gem"
        rg_in = lib/"ruby/#{api_version}"
        rg_gems_in = lib/"ruby/gems/#{api_version}"

        # Remove bundled Rubygem and Bundler
        rm_r rg_in/"bundler"
        rm rg_in/"bundler.rb"
        rm_r Dir[rg_gems_in/"gems/bundler-*"]
        rm Dir[rg_gems_in/"specifications/default/bundler-*.gemspec"]
        rm_r rg_in/"rubygems"
        rm rg_in/"rubygems.rb"
        rm bin/"gem"

        # Drop in the new version.
        rg_in.install Dir[buildpath/"vendor_gem/lib/*"]
        (rg_gems_in/"gems").install Dir[buildpath/"vendor_gem/gems/*"]
        (rg_gems_in/"specifications/default").install Dir[buildpath/"vendor_gem/specifications/default/*"]
        bin.install buildpath/"vendor_gem/bin/gem" => "gem"
        bin.install buildpath/"vendor_gem/bin/bundle" => "bundle"
        bin.install buildpath/"vendor_gem/bin/bundler" => "bundler"
      end
    end

    # Customize rubygems to look/install in the global gem directory
    # instead of in the Cellar, making gems last across reinstalls
    config_file = lib/"ruby/#{api_version}/rubygems/defaults/operating_system.rb"
    config_file.write rubygems_config
  end

  # Since Gem ships Bundle we want to provide that full/expected installation
  # but to do so we need to handle the case where someone has previously
  # installed bundle manually via `gem install`.
  # TODO: remove the `remove` step when enabling default_user_install
  post_install_steps do
    remove "{{HOMEBREW_PREFIX}}/lib/ruby/gems/{{version.major_minor}}.0/gems/bundler-*", recursive: true
    on_macos do
      if_path_exists "opt/ruby@{{version.major_minor}}/lib/libruby.{{version.major_minor}}.dylib",
                     base: :homebrew_prefix do
        change_dylib_id "lib/libruby.dylib",
                        "{{HOMEBREW_PREFIX}}/opt/ruby@{{version.major_minor}}/" \
                        "lib/libruby.{{version.major_minor}}.dylib",
                        resolve_source: true
      end
    end
  end

  def rubygems_config
    <<~RUBY
      module Gem
        class << self
          alias :old_default_dir :default_dir
          alias :old_default_path :default_path
          alias :old_default_bindir :default_bindir
          alias :old_ruby :ruby
          alias :old_default_specifications_dir :default_specifications_dir
        end

        # TODO: enable this with Ruby 4.1
        #
        # def self.default_user_install
        #   return true unless ENV.key?("GEM_HOME")
        #
        #   false
        # end

        def self.default_dir
          path = [
            "#{HOMEBREW_PREFIX}",
            "lib",
            "ruby",
            "gems",
            RbConfig::CONFIG['ruby_version']
          ]

          @homebrew_path ||= File.join(*path)
        end

        def self.private_dir
          path = if defined? RUBY_FRAMEWORK_VERSION then
                   [
                     File.dirname(RbConfig::CONFIG['sitedir']),
                     'Gems',
                     RbConfig::CONFIG['ruby_version']
                   ]
                 elsif RbConfig::CONFIG['rubylibprefix'] then
                   [
                    RbConfig::CONFIG['rubylibprefix'],
                    'gems',
                    RbConfig::CONFIG['ruby_version']
                   ]
                 else
                   [
                     RbConfig::CONFIG['libdir'],
                     ruby_engine,
                     'gems',
                     RbConfig::CONFIG['ruby_version']
                   ]
                 end

          @private_dir ||= File.join(*path)
        end

        def self.default_path
          if Gem.user_home && File.exist?(Gem.user_home)
            [user_dir, default_dir, old_default_dir, private_dir]
          else
            [default_dir, old_default_dir, private_dir]
          end
        end

        def self.default_bindir
          "#{rubygems_bindir}"
        end

        def self.ruby
          "#{opt_bin}/ruby"
        end

        # https://github.com/Homebrew/homebrew-core/issues/40872#issuecomment-542092547
        # https://github.com/Homebrew/homebrew-core/pull/48329#issuecomment-584418161
        def self.default_specifications_dir
          File.join(Gem.old_default_dir, "specifications", "default")
        end
      end
    RUBY
  end

  def caveats
    # TODO: update path when enabling `Gem.default_user_install`
    <<~EOS
      By default, binaries installed by gem will be placed into:
        #{rubygems_bindir}

      You may want to add this to your PATH.
    EOS
  end

  test do
    hello_text = shell_output("#{bin}/ruby -e 'puts :hello'")
    assert_equal "hello\n", hello_text

    assert_equal api_version, determine_api_version

    ENV["GEM_HOME"] = testpath
    system bin/"gem", "install", "json"
    if OS.mac?
      parser = testpath.glob("gems/json-*/lib/json/ext/parser.bundle").first
      assert_includes MachO::Tools.dylibs(parser), "#{versioned_opt_prefix}/lib/libruby.#{version.major_minor}.dylib"
    end

    (testpath/"Gemfile").write <<~RUBY
      source 'https://rubygems.org'
      gem 'github-markup'
    RUBY
    system bin/"bundle", "exec", "ls" # https://github.com/Homebrew/homebrew-core/issues/53247
    system bin/"bundle", "install", "--binstubs=#{testpath}/bin"
    assert_path_exists testpath/"bin/github-markup", "github-markup is not installed in #{testpath}/bin"
  end
end
