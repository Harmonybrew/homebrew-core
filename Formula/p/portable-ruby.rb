require File.expand_path("../../Abstract/portable-formula", __dir__)

class PortableRuby < PortableFormula
  desc "Powerful, clean, object-oriented scripting language"
  homepage "https://www.ruby-lang.org/"
  url "https://cache.ruby-lang.org/pub/ruby/4.0/ruby-4.0.7.tar.gz"
  sha256 "911ace20f90d068ca0e4dda6d0e4f0f81e52e52f2dd4f4004c721e253412e82d"
  license "Ruby"
  revision 4

  # This regex restricts matching to versions other than X.Y.0.
  livecheck do
    formula "ruby"
    regex(/href=.*?ruby[._-]v?(\d+\.\d+\.(?:(?!0)\d+)(?:\.\d+)*)\.t/i)
  end

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "2e4f0c7bdd3e25d27e4a1c64e2f8c59e12333036d891f4bddaf4891ffe6f5b9f"
  end

  # OHOS: the tap patch below rewrites configure.ac, so the build must
  # regenerate configure and therefore needs autoconf.
  depends_on "autoconf" => :build if OS.ohos?
  depends_on "pkgconf" => :build
  depends_on "portable-libyaml" => :build
  depends_on "portable-openssl" => :build

  on_linux do
    depends_on "portable-libffi" => :build
    depends_on "portable-libxcrypt" => :build
    depends_on "portable-zlib" => :build
  end

  resource "msgpack" do
    url "https://rubygems.org/downloads/msgpack-1.8.0.gem"
    sha256 "e64ce0212000d016809f5048b48eb3a65ffb169db22238fb4b72472fecb2d732"

    livecheck do
      url "https://rubygems.org/api/v1/versions/msgpack.json"
      strategy :json do |json|
        json.first["number"]
      end
    end
  end

  resource "bootsnap" do
    url "https://rubygems.org/downloads/bootsnap-1.24.5.gem"
    sha256 "36b677448524d279b470469aabd5dff4a980e3fa4931a0df68da4a500eb1b6c4"

    livecheck do
      url "https://rubygems.org/api/v1/versions/bootsnap.json"
      strategy :json do |json|
        json.first["number"]
      end
    end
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
      file "Patches/ruby/0003-dir-retry-eintr.patch"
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
      file "Patches/ruby/0004-file-retry-eintr.patch"
    end
  end

  def install
    # Remove almost all bundled gems and replace with our own set.
    rm_r ".bundle"
    # Allowed gem dependency tree:
    # - debug
    # - fiddle
    # - irb
    #   - reline
    #   - rdoc
    # - rake
    allowed_gems = %w[debug fiddle irb rake reline rdoc]
    bundled_gems = File.foreach("gems/bundled_gems").select do |line|
      line.blank? || line.start_with?("#") || allowed_gems.any? { |gem| line.match?(/\A#{Regexp.escape(gem)}\s/) }
    end
    rm_r(Dir["gems/*.gem"].reject do |gem_path|
      gem_basename = File.basename(gem_path)
      allowed_gems.any? { |gem| gem_basename.match?(/\A#{Regexp.escape(gem)}-\d/) }
    end)
    resources.each do |resource|
      resource.stage "gems"
      bundled_gems << "#{resource.name} #{resource.version}\n"
    end
    File.write("gems/bundled_gems", bundled_gems.join)

    libyaml = Formula["portable-libyaml"]
    libxcrypt = Formula["portable-libxcrypt"]
    openssl = Formula["portable-openssl"]
    libffi = Formula["portable-libffi"]
    zlib = Formula["portable-zlib"]

    args = portable_configure_args + %W[
      --prefix=#{prefix}
      --enable-load-relative
      --with-static-linked-ext
      --with-baseruby=#{RbConfig.ruby}
      --with-out-ext=win32,win32ole
      --without-gmp
      --disable-install-doc
      --disable-install-rdoc
      --disable-dependency-tracking
    ]

    # OHOS: platform must be `aarch64-linux-ohos`; the host triplet's OS field
    # otherwise carries the libc (`aarch64-linux-musl-ohos`).
    args << "--host=aarch64-linux" if OS.ohos?

    # The Intel bottle is cross-built on a GitHub macos-15 runner whose Xcode
    # ships <stdckdint.h>, so configure bakes HAVE_STDCKDINT_H into the shipped
    # config.h and native gem builds on older Xcode/CLT fail to find it.
    args << "ac_cv_header_stdckdint_h=no" if OS.mac? && Hardware::CPU.intel?

    # Disable sigaltstack on OHOS (aarch64/musl) to prevent segmentation faults.
    # Ruby's conservative GC scans the stack. On OHOS musl, malloc-allocated
    # signal stacks only guarantee 8-byte alignment, whereas AArch64 signal
    # frames (ucontext_t) require strict 16-byte alignment. This mismatch
    # causes the GC to misinterpret non-pointer data as valid pointers, leading
    # to a segmentation fault. Using the main thread stack (typically 8MB)
    # avoids this alignment issue entirely.
    args << "ac_cv_func_sigaltstack=no" if OS.ohos?

    # We don't specify OpenSSL as we want it to use the pkg-config, which `--with-openssl-dir` will disable
    args += %W[
      --with-libyaml-dir=#{libyaml.opt_prefix}
    ]

    if OS.linux?
      ENV["XCFLAGS"] = "-I#{libxcrypt.opt_include}"
      ENV["XLDFLAGS"] = "-L#{libxcrypt.opt_lib}"

      args += %W[
        --with-libffi-dir=#{libffi.opt_prefix}
        --with-zlib-dir=#{zlib.opt_prefix}
      ]

      # Ensure compatibility with older Ubuntu when built with Ubuntu 22.04
      args << "MKDIR_P=/bin/mkdir -p"

      # Don't make libruby link to zlib as it means all extensions will require it
      # It's also not used with the older glibc we use anyway
      args << "ac_cv_lib_z_uncompress=no"
    end

    # Append flags rather than override
    ENV["cflags"] = ENV.delete("CFLAGS")
    ENV["cppflags"] = ENV.delete("CPPFLAGS")
    ENV["cxxflags"] = ENV.delete("CXXFLAGS")

    # Cross-compiled builds on macOS need BUILTIN_BINARY=yes to ensure
    # builtins are properly generated. Without this, gem_prelude and
    # RbConfig don't work correctly. This works because our cross-compile
    # is "safe" - the binary still runs on the build machine.
    # miniruby needs to be force enabled for this to work.
    make_args = []
    if OS.mac? && CROSS_COMPILING
      ENV["MINIRUBY"] = "./miniruby -I$(srcdir)/lib -I. -I$(EXTOUT)/common"
      make_args << "BUILTIN_BINARY=yes"
      make_args << "PREP=miniruby"
      make_args << "RUNRUBY_COMMAND=$(MINIRUBY) $(tooldir)/runruby.rb --extout=$(EXTOUT) $(RUNRUBYOPT)"
    end

    # OHOS: the tap patch rewrites configure.ac, so regenerate the shipped
    # configure before building.
    system "autoconf" if OS.ohos?
    system "./configure", *args
    system "make", "extract-gems"

    # OHOS: bootsnap opens source and cache files with a bare open(2) and never
    # retries EINTR. Ruby itself installs a SIGCHLD handler without SA_RESTART,
    # so on hmdfs (where open(2) can block on the filesystem daemon) any child
    # process exit can interrupt it, surfacing as `Errno::EINTR` from `require`.
    # https://atomgit.com/Harmonybrew/brew/issues/10
    if OS.ohos?
      bootsnap_source = ".bundle/gems/bootsnap-#{resource("bootsnap").version}"
      bootsnap_patch = File.expand_path("../../Patches/ruby/0002-bootsnap-retry-eintr.patch", __dir__)
      system "patch", "--batch", "--forward", "-p1", "-d", bootsnap_source, "-i", bootsnap_patch
    end

    system "make", *make_args

    # Add a helper load path file so bundled gems can be easily used (used by brew's standalone/init.rb)
    system "make", "ruby.pc"
    arch = Utils.safe_popen_read("pkg-config", "--variable=arch", "./ruby-#{version.major_minor}.pc").chomp
    mkdir_p "lib/#{arch}"
    File.open("lib/#{arch}/portable_ruby_gems.rb", "w") do |file|
      (Dir["extensions/*/*/*", base: ".bundle"] + Dir["gems/*/lib", base: ".bundle"]).each do |require_path|
        file.write <<~RUBY
          $:.unshift "\#{RbConfig::CONFIG["rubylibprefix"]}/gems/\#{RbConfig::CONFIG["ruby_version"]}/#{require_path}"
        RUBY
      end
    end

    system "make", "install", *make_args

    abi_version = `#{bin}/ruby -rrbconfig -e 'print RbConfig::CONFIG["ruby_version"]'`
    abi_arch = `#{bin}/ruby -rrbconfig -e 'print RbConfig::CONFIG["arch"]'`

    if OS.linux?
      inreplace lib/"ruby/#{abi_version}/#{abi_arch}/rbconfig.rb" do |s|
        if OS.ohos?
          # OHOS: also drop the build-time install path so rbconfig stays relocatable.
          s.gsub! ENV.cxx, "c++"
          s.gsub! ENV.cc, "cc"
          s.gsub! "/usr/bin/install", "install"
        else
          # C++ compiler might have been disabled because we break it with glibc@* builds
          s.sub!(/(CONFIG\["CXX"\] = )"false"/, '\\1"c++"')
        end
      end

      # Ship libcrypt.a so that building native gems doesn't need system libcrypt installed.
      cp libxcrypt.lib/"libcrypt.a", lib/"libcrypt.a"
    end

    libexec.mkpath
    cp openssl.libexec/"etc/openssl/cert.pem", libexec/"cert.pem"
    openssl_rb = lib/"ruby/#{abi_version}/openssl.rb"
    inreplace openssl_rb, "require 'openssl.so'", <<~RUBY.chomp
      ENV["PORTABLE_RUBY_SSL_CERT_FILE"] = ENV["SSL_CERT_FILE"] || File.expand_path("../../libexec/cert.pem", RbConfig.ruby)
      \\0
    RUBY
  end

  test do
    cp_r Dir["#{prefix}/*"], testpath
    ENV["PATH"] = "/usr/bin:/bin"
    ruby = (testpath/"bin/ruby").realpath
    assert_equal version.to_s.split("-").first, shell_output("#{ruby} -e 'puts RUBY_VERSION'").chomp
    assert_equal ruby.to_s, shell_output("#{ruby} -e 'puts RbConfig.ruby'").chomp
    assert_equal "3632233996",
      shell_output("#{ruby} -rzlib -e 'puts Zlib.crc32(\"test\")'").chomp
    assert_equal '{"a" => "b"}',
      shell_output("#{ruby} -ryaml -e 'puts YAML.load(\"a: b\")'").chomp
    assert_equal "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
      shell_output("#{ruby} -ropenssl -e 'puts OpenSSL::Digest::SHA256.hexdigest(\"\")'").chomp
    assert_match "200",
      shell_output("#{ruby} -ropen-uri -e 'URI.open(\"https://google.com\") { |f| puts f.status.first }'").chomp
    system ruby, "-rrbconfig", "-e", <<~RUBY
      Gem.discover_gems_on_require = false
      require "portable_ruby_gems"
      require "debug"
      require "fiddle"
      require "bootsnap"
    RUBY
    system testpath/"bin/rake", "--version"
    system testpath/"bin/irb", "--version"
    system testpath/"bin/gem", "environment"
    system testpath/"bin/bundle", "init"
    # install gem with native components
    system testpath/"bin/gem", "install", "oj"
    assert_match "Oj",
      shell_output("#{ruby} -roj -e 'puts Oj.name'")
  end
end
