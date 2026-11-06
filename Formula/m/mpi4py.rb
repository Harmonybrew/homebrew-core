class Mpi4py < Formula
  desc "Python bindings for MPI"
  homepage "https://mpi4py.github.io/"
  url "https://github.com/mpi4py/mpi4py/releases/download/4.1.2/mpi4py-4.1.2.tar.gz"
  sha256 "56860286dc45f20e8821e93cb06669e30462348bf866f685553fa4b712d58d02"
  license "BSD-3-Clause"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "4f128916ca28ce75b6c3370e761fcb700db8debf4b77816366bf2cc5c1f6545c"
  end

  depends_on "open-mpi"
  depends_on "python@3.15"

  def install
    system python3, "-m", "pip", "install", *std_pip_args(build_isolation: true), "."
  end

  test do
    system python3, "-c", "import mpi4py"
    system python3, "-c", "import mpi4py.MPI"
    system python3, "-c", "import mpi4py.futures"

    if OS.ohos?
      # The OHOS test environment runs as root, where PRRTE refuses to launch
      # MPI processes unless this option is given.
      system "mpiexec", "-n", ENV.make_jobs, "--use-hwthread-cpus", "--allow-run-as-root",
             python3, "-m", "mpi4py.run", "-m", "mpi4py.bench", "helloworld"
      system "mpiexec", "-n", ENV.make_jobs, "--use-hwthread-cpus", "--allow-run-as-root",
             python3, "-m", "mpi4py.run", "-m", "mpi4py.bench", "ringtest", "-l", "10", "-n", "1024"
    else
      system "mpiexec", "-n", ENV.make_jobs, "--use-hwthread-cpus",
             python3, "-m", "mpi4py.run", "-m", "mpi4py.bench", "helloworld"
      system "mpiexec", "-n", ENV.make_jobs, "--use-hwthread-cpus",
             python3, "-m", "mpi4py.run", "-m", "mpi4py.bench", "ringtest", "-l", "10", "-n", "1024"
    end
  end
end
