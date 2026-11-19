class Yamlresume < Formula
  desc "Resumes as code in YAML"
  homepage "https://github.com/yamlresume/yamlresume"
  url "https://registry.npmjs.org/yamlresume/-/yamlresume-0.18.1.tgz"
  sha256 "f5be97cd293c29d0f8786427c2072c1e3d9b0cf8913533061c094fe8c785da27"
  license "MIT"

  bottle do
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ab4a44419f5418b74da34631dabbe0eb2408d4e1e07312f295892cdb99b9907f"
  end

  depends_on "node"

  on_linux do
    depends_on "fontconfig" # for font-list to run fc-list
  end

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")

    if OS.ohos?
      # font-list only recognises darwin, win32 and linux. Node reports
      # "openharmony" on this platform, so importing the module throws before
      # the CLI can print its version. Its linux backend only wraps fc-list,
      # which works here via the fontconfig dependency, so map OHOS to it.
      # Patch after npm install because font-list belongs to the dependency
      # tree rather than to the yamlresume tarball.
      system "patch", "-p1", "-d", libexec/"lib/node_modules/yamlresume/node_modules/font-list",
             "-i", tap.path/"Patches/yamlresume/0001-font-list-ohos-platform.patch"
    end

    return unless OS.mac?

    # Replace prebuilt binary by compiling based on upstream build script:
    # https://github.com/oldj/node-font-list/blob/master/scripts/build-darwin.sh
    cd libexec/"lib/node_modules/yamlresume/node_modules/font-list/libs/darwin" do
      rm("fontlist")
      system ENV.cc, "fontlist.m", "-framework", "AppKit", "-framework", "Foundation", "-o", "fontlist"
    end
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/yamlresume --version")

    system bin/"yamlresume", "new"
    assert_match "YAMLResume provides a builtin schema", (testpath/"resume.yml").read

    output = shell_output("#{bin}/yamlresume validate resume.yml")
    assert_match "Resume validation passed", output
  end
end
