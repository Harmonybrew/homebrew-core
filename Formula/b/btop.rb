class Btop < Formula
  desc "Resource monitor. C++ version and continuation of bashtop and bpytop"
  homepage "https://github.com/aristocratos/btop"
  url "https://github.com/aristocratos/btop/archive/refs/tags/v1.4.8.tar.gz"
  sha256 "67e07c21b770a6d884c5e50ba1d2cfc90732ea57459367d8732ec7ecbeb3be5f"
  license "Apache-2.0"
  head "https://github.com/aristocratos/btop.git", branch: "main"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "591099cc348c8ec7e51047f7606d5eb00505a08dcc2fa8097bff66e65b617ca3"
  end

  depends_on "lowdown" => :build

  if OS.ohos?
    # The OHOS SDK Clang 15 lacks the C++23 library features btop requires
    # (std::expected, std::ranges::to), so build with Homebrew LLVM's clang and
    # link libc++ statically to avoid a runtime dependency on LLVM.
    depends_on "llvm" => :build

    # OHOS libc does not provide pthread_timedjoin_np(); use the existing
    # Apple/BSD pthread_join code path.
    patch do
      file "Patches/btop/0001-ohos-pthread-timedjoin.patch"
    end
  end

  on_macos do
    depends_on "coreutils" => :build
    depends_on "llvm" => :build if DevelopmentTools.clang_build_version <= 1600
  end

  unless OS.ohos?
    fails_with :clang do
      build 1600
      cause "Requires C++23 support for `std::ranges::to`"
    end

    fails_with :gcc do
      version "13"
      cause "Requires C++23 support for `std::ranges::to`"
    end
  end

  def install
    if OS.ohos?
      llvm = formula_opt_prefix("llvm")
      libcxx = llvm/"lib/aarch64-linux-ohos"
      libcxx_runtime = libexec/"btop"
      libcxx_runtime.mkpath
      cp libcxx/"libc++_shared.so", libcxx_runtime/"libc++_shared.so"

      system "make",
             "CXX=#{formula_opt_bin("llvm")}/clang++ -stdlib=libc++ -I#{llvm}/include/c++/v1 " \
             "-L#{libcxx} -L#{libcxx_runtime} -Wl,-rpath,#{libcxx_runtime} " \
             "-lc++ -lc++abi -lunwind",
             "STRIP=true"
    else
      system "make", "CXX=#{ENV.cxx}", "STRIP=true"
    end
    system "make", "PREFIX=#{prefix}", "install"
  end

  test do
    # The build will silently skip the manpage if it can't be built,
    # so let's double-check that it was.
    assert_path_exists man1/"btop.1"

    require "pty"
    require "io/console"

    config = (testpath/".config/btop")
    mkdir config/"themes"
    begin
      (config/"btop.conf").write <<~EOS
        #? Config file for btop v. #{version}

        update_ms=2000
        log_level=DEBUG
      EOS

      r, w, pid = PTY.spawn(bin/"btop", "--force-utf")
      r.winsize = [80, 130]
      sleep 5
      w.write "q"
    rescue Errno::EIO
      # Apple silicon raises EIO
    end

    log = (testpath/".local/state/btop.log").read
    # SMC is not available in VMs.
    log = log.lines.grep_v(/ERROR:.* SMC /).join if Hardware::CPU.virtualized?
    assert_match "===> btop++ v#{version}", log
    refute_match(/ERROR:/, log)
  ensure
    Process.kill("TERM", pid)
  end
end
