class AsyncProfiler < Formula
  desc "Sampling CPU & HEAP profiler for Java using AsyncGetCallTrace + perf_events"
  homepage "https://github.com/async-profiler/async-profiler"
  url "https://github.com/async-profiler/async-profiler/archive/refs/tags/v4.6.tar.gz"
  sha256 "f1c8d0a1afac4330d1b4d1bc911874516bc06109d1f5c87d2ff699d9ef4b39cb"
  license "Apache-2.0"
  head "https://github.com/async-profiler/async-profiler.git", branch: "master"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "88dd3b56b4c5e28f3ba7163e5ac4506e9b87c35a5f6e74dff80342ed280cfdcc"
  end

  depends_on "cmake" => :build
  depends_on "openjdk" => [:build, :test]

  deny_network_access!

  if OS.ohos?
    # OHOS uses a musl libc that does not provide dlinfo(); skip the shared
    # library base-address verification that depends on it.
    patch do
      file "Patches/async-profiler/0001-ohos-musl-no-dlinfo.patch"
    end
  end

  def install
    args = []
    args << "COMMIT_TAG=#{Utils.git_head}" if build.head?

    system "make", *args, "all"

    bin.install Dir["build/bin/*"]
    lib.install Dir["build/lib/*"]
    libexec.install Dir["build/jar/*"]
  end

  test do
    # Set JAVA_HOME for tools that need it (like jfrconv)
    ENV["JAVA_HOME"] = formula_opt_prefix("openjdk")

    # Verify version output
    output = shell_output("#{bin}/asprof --version")

    assert_match version.to_s, output

    # Create a simple Java program that sleeps for testing
    (testpath/"Main.java").write <<~JAVA
      public class Main {
        public static void main(String[] args) throws Exception {
          Thread.sleep(Integer.parseInt(args[0]));
        }
      }
    JAVA

    # The profiler can begin started as a JVMTI agent
    agent_lib = shared_library("libasyncProfiler")
    system formula_opt_bin("openjdk")/"java",
           "-agentpath:#{lib}/#{agent_lib}=start,event=cpu,lock=10ms,file=test-profile-via-lib.jfr",
           testpath/"Main.java", "2"
    assert_path_exists testpath/"test-profile-via-lib.jfr"

    # JFR converter can convert the JFR file to pprof
    system bin/"jfrconv",
           "-o", "pprof",
           testpath/"test-profile-via-lib.jfr",
           testpath/"test-profile-via-lib.pprof"
    assert_path_exists testpath/"test-profile-via-lib.pprof"
  end
end
