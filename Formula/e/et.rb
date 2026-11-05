class Et < Formula
  desc "Remote terminal with IP roaming"
  homepage "https://mistertea.github.io/EternalTerminal/"
  url "https://github.com/MisterTea/EternalTerminal/archive/refs/tags/et-v7.1.1.tar.gz"
  sha256 "7f5ab26f5cc18e66184d806648a2437c447b549ca106a7e6107f793435e39270"
  license "Apache-2.0"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "f8e54c2b4374bac771a1f3560e3dd450d975ef1305fbdc3e80d6431b0385a01f"
  end

  depends_on "cmake" => :build
  depends_on "pkgconf" => :build
  depends_on "abseil"
  depends_on "libsodium"
  depends_on "openssl@4"
  depends_on "protobuf"

  on_linux do
    depends_on "brotli"
    depends_on "zlib-ng-compat"
  end

  allow_network_access! :test

  if OS.ohos?
    # OHOS's musl toolchain has no standalone libatomic; the compiler
    # builtins provide the atomics this project uses.
    patch do
      file "Patches/et/0001-ohos-no-libatomic.patch"
    end

    # OHOS's musl libc has no getpass(3); use a local termios fallback.
    patch do
      file "Patches/et/0002-ohos-getpass-fallback.patch"
    end

    # Upstream's libgcc_s link workaround is Linux/glibc specific; OHOS
    # has no libgcc_s.
    patch do
      file "Patches/et/0003-ohos-no-libgcc-s.patch"
    end
  end

  def install
    # https://github.com/protocolbuffers/protobuf/issues/9947
    ENV.append_to_cflags "-DNDEBUG"
    # Avoid over-linkage to `abseil`.
    ENV.append "LDFLAGS", "-Wl,-dead_strip_dylibs" if OS.mac?

    args = %W[
      -DDISABLE_VCPKG=ON
      -DDISABLE_SENTRY=ON
      -DDISABLE_TELEMETRY=ON
      -DBUILD_TESTING=OFF
      -DPYTHON_EXECUTABLE=#{which("python3")}
    ]

    if OS.ohos?
      # Tell the source build to skip the unavailable libatomic.
      args << "-DOHOS=ON"
    end

    system "cmake", "-S", ".", "-B", "build", *args, *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"

    # Remove Windows-specific script
    rm bin/"et1.cmd"

    etc.install "etc/et.cfg"
  end

  unless OS.ohos?
    service do
      run [opt_bin/"etserver", "--cfgfile", etc/"et.cfg"]
      keep_alive false
      working_dir HOMEBREW_PREFIX
      error_log_path var/"log/et/etserver.err"
      log_path var/"log/et/etserver.log"
      require_root true
    end
  end

  test do
    port = free_port
    # Avoid the default `$HOME/.local/share/etserver` fifo directory, whose
    # ancestor checks open `/` for reading and fail inside the Linux sandbox.
    pid = spawn bin/"etserver", "--port", port.to_s, "--serverfifo", testpath/"etserver.fifo", "--logtostdout"

    require "socket"
    Timeout.timeout(60) do
      loop do
        TCPSocket.open("127.0.0.1", port).close
        break
      rescue Errno::ECONNREFUSED
        sleep 1
      end
    end
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
