class Autorestic < Formula
  desc "High level CLI utility for restic"
  homepage "https://autorestic.vercel.app/"
  url "https://github.com/cupcakearmy/autorestic/archive/refs/tags/v1.8.3.tar.gz"
  sha256 "2f9ccdb83621530ebda4d22373554af45eeb550d32924a82249dbc66cb867726"
  license "Apache-2.0"
  head "https://github.com/cupcakearmy/autorestic.git", branch: "master"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "806d2860cdeec1be022a891840625e7a1a0aa87e4c569811b4dbab5054c9377c"
  end

  depends_on "go" => :build
  depends_on "restic"

  deny_network_access!

  def fetch
    system "go", "mod", "download"
  end

  def install
    system "go", "build", *std_go_args

    generate_completions_from_executable(bin/"autorestic", shell_parameter_format: :cobra)
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/autorestic --version")

    require "yaml"
    config = {
      "locations" => { "foo" => { "from" => "repo", "to" => ["bar"] } },
      "backends"  => { "bar" => { "type" => "local", "key" => "secret", "path" => "data" } },
    }
    config["version"] = 2

    (testpath/".autorestic.yml").write config.to_yaml
    (testpath/"repo/test.txt").write("This is a testfile")

    system bin/"autorestic", "check"
    system bin/"autorestic", "backup", "-a"

    # `autorestic restore` recreates the absolute source path; on Linux CI restic then fails to
    # chown the root-owned parents (/var, /var/tmp). Read the file back with `restic dump` instead.
    ENV["RESTIC_PASSWORD"] = "secret"
    output = shell_output("#{formula_opt_bin("restic")}/restic -r #{testpath}/data " \
                          "dump latest #{testpath}/repo/test.txt")
    assert_equal "This is a testfile", output.chomp
  end
end
