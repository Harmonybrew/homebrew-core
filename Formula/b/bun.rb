class Bun < Formula
  desc "Incredibly fast JavaScript runtime, bundler, test runner, and package manager"
  homepage "https://bun.com/"
  url "https://github.com/oven-sh/bun/archive/refs/tags/bun-v1.4.5.tar.gz"
  sha256 "118dc25c12ec4ef3d95b597866a477079e170a071c79ccebca90954e05b0215e"
  license all_of: [
    "MIT",
    "LGPL-2.0-or-later", # JavaScriptCore

    # Other libraries, https://github.com/oven-sh/bun/blob/main/LICENSE.md#linked-libraries
    # Unlike upstream, OHOS statically links ICU, so its license is included rather than ignored.
    "Apache-2.0",        # boringssl, simdutf, uSockets, highway, uWebsockets, Tigerbeetle
    "BSD-2-Clause",      # libarchive, libbase64, libspng
    "BSD-3-Clause",      # lol-html, libwebp, zstd
    "IJG",               # libjpeg-turbo
    "ISC",               # glob-parent, eslint-plugin-promise, @handlebars/parser
    "LGPL-2.1-or-later", # tinycc
    "Unicode-3.0",       # ICU
    "Zlib",              # zlib-ng
    "Apache-2.0" => { with: "LLVM-exception" }, # __cxa_thread_atexit
  ]
  compatibility_version 1

  livecheck do
    url :stable
    regex(/^bun[._-]v?(\d+(?:\.\d+)+)$/i)
  end

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "e465fbeb8bc84528275774977b6051afabdab75d87cf8b290244ea72aea3ea13"
  end

  depends_on "cmake" => :build
  # Homebrew's system Git fallback replaces stdin, breaking dependency patches.
  depends_on "git" => :build if OS.ohos?
  # for the WebKit build
  depends_on "gperf" => :build if OS.ohos?
  depends_on "llvm" => :build # bun 1.4.5 requires LLVM 23.1.x (#34299)
  depends_on "ninja" => :build
  depends_on "patchelf" => :build if OS.ohos?
  depends_on "rust" => :build

  uses_from_macos "llvm" => :build
  uses_from_macos "perl" => :build # for webkit
  uses_from_macos "python" => :build # for webkit
  uses_from_macos "ruby" => :build # for webkit
  uses_from_macos "unzip" => :build

  on_linux do
    depends_on "icu4c@78" => :build if OS.ohos?
    depends_on "lld" => :build
    depends_on "icu4c@78" unless OS.ohos?
  end

  on_intel do
    depends_on "nasm" => :build
  end

  fails_with :gcc do
    cause "uses clang-specific flags"
  end

  # Bootstrap with the same Bun version as upstream CI,
  # https://github.com/oven-sh/bun/blob/bun-v#{version}/scripts/build/ci-images/spec.ts
  resource "bootstrap" do
    checksums = {
      "linux-x64"      => "bf8ccbfb2b0b80159e0f9a6d15c55317add8077534dbc6130a3edb52fccb395c",
      "linux-aarch64"  => "baa6bb36f51d6e58561e02bbea825038a9df454f673d6d776e8bbf86f8c7850e",
      "darwin-x64"     => "50a3491f73abc2fe81673171a85762d3bc2cc1680ccecadd983de99adf77977e",
      "darwin-aarch64" => "c240d7f0ccb90c263a849fcdb09b7ee62630d921348ed6aafda86b9d577bc510",
    }

    version "1.4.4"

    on_macos do
      on_arm do
        url "https://github.com/oven-sh/bun/releases/download/bun-v#{version}/bun-darwin-aarch64.zip"
        sha256 checksums["darwin-aarch64"]
      end
      on_intel do
        url "https://github.com/oven-sh/bun/releases/download/bun-v#{version}/bun-darwin-x64.zip"
        sha256 checksums["darwin-x64"]
      end
    end
    on_linux do
      on_arm do
        url "https://github.com/oven-sh/bun/releases/download/bun-v#{version}/bun-linux-aarch64.zip"
        sha256 checksums["linux-aarch64"]
      end
      on_intel do
        url "https://github.com/oven-sh/bun/releases/download/bun-v#{version}/bun-linux-x64.zip"
        sha256 checksums["linux-x64"]
      end
    end
  end

  if OS.ohos?
    # Do not use `depends_on "glibc"` here: Homebrew adds every keg-only
    # dependency's include directory to HOMEBREW_INCLUDE_PATHS, even with
    # :no_linkage. glibc installs libc headers and depends on linux-headers@6.8,
    # so those headers would pollute builds that must use the OHOS SDK.
    resource "bootstrap-glibc" do
      on_arm do
        url "https://harmonybrew.atomgit.com/bottles/glibc-2.39_4.arm64_ohos.bottle.tar.gz"
        sha256 "52690e1a0e44df4f58b08c28203f3b7e8076c0b6cb08cf7450fa5103bac08976"
      end
    end
  end

  # Some patches target bun's own vendored-dep `patches/*.patch`, hence `.patch.patch`.
  patch_root = Pathname(__dir__).parent.parent
  Dir[(patch_root/"Patches/bun/*.patch").to_s].each do |path|
    patch do
      file Pathname(path).relative_path_from(patch_root).to_s
    end
  end

  # Allow building with Rust 1.100.0 until release with https://github.com/oven-sh/bun/pull/49051
  patch do
    url "https://raw.githubusercontent.com/Homebrew/homebrew-core/26a5d91146e5125dc742d224c15a72bc8cc03b38/Patches/bun/rust-1.100.0.diff"
    sha256 "2221d8bbffa47b1002e8fc8da7d5b35c57945805953d0c699d136591d9d1a08c"
  end

  # Build patches for clang 23 and the macOS 27 SDK,
  # https://github.com/oven-sh/bun/issues/41141
  # Also replaces nightly-only `core::mem::type_info::of` to build with stable Rust
  patch :DATA

  # Performing a manual shallow git clone since a full clone of WebKit repo is ~18GB in size
  # and brew's unpack strategy will duplicate a resource requiring over 36GB of disk space.
  # This exceeds limit of GitHub-hosted runners. A shallow git clone is instead ~7GB.
  def fetch_webkit
    webkit_version = File.read("scripts/build/deps/webkit.ts")[/WEBKIT_VERSION = "(\h+)"/i, 1]
    odie "Unable to find WebKit version!" if webkit_version.blank?

    clone_args = %W[
      --branch=autobuild-#{webkit_version}
      --config=advice.detachedHead=false
      --config=core.fsmonitor=false
      --depth=1
    ]
    system "git", "clone", *clone_args, "https://github.com/oven-sh/WebKit.git", "vendor/WebKit"

    # Homebrew's swiftc shim causes misconfiguration as Apple expects a valid installation
    on_linux do
      inreplace "vendor/WebKit/Source/cmake/WebKitFeatures.cmake",
                "find_program(_WEBKIT_PROBE_SWIFTC NAMES swiftc)", ""
    end

    if OS.ohos?
      system "git", "-C", "vendor/WebKit", "apply", buildpath/"patches/webkit/suspend-resume.patch"
    end
  end

  # Based on https://github.com/oven-sh/bun/blob/main/CONTRIBUTING.md#building-webkit-locally--debug-mode-of-jsc
  def install
    bootstrap_version = File.read("scripts/build/ci-images/spec.ts")[/^\s*bun: \{\n\s*version: "(\d+(?:\.\d+)+)"/m, 1]
    odie "Update bootstrap to #{bootstrap_version}" if resource("bootstrap").version != bootstrap_version

    # Upstream only allows building for specific microarchitectures they support
    # so we need to patch build scripts to be compatible with our CPU targets
    # as part of compilation occurs outside of our superenv.
    if Hardware::CPU.intel?
      inreplace "scripts/build/flags.ts", "-march=nehalem", ENV["HOMEBREW_OPTFLAGS"].to_s
      # 1.4.1 raised libspng's x64 SIMD floor from SSE2 to SSE4.1 to match the
      # nehalem target replaced above. Our baseline has no SSE4.1, and the
      # defilter paths are `always_inline`, so drop back to the 1.4.0 level.
      inreplace "scripts/build/deps/libspng.ts", "{ SPNG_SSE: 4 }", "{ SPNG_SSE: 1 }"
    elsif OS.linux? && Hardware::CPU.arm64?
      inreplace "scripts/build/flags.ts", "-march=armv8-a+crc", ENV["HOMEBREW_OPTFLAGS"].to_s
    end

    if OS.ohos?
      ENV.append "CPLUS_INCLUDE_PATH", formula_opt_include("icu4c@78")
      ENV.prepend_path "LIBRARY_PATH", formula_opt_lib("icu4c@78")
      inreplace "scripts/build/bun.ts",
                '"-licudata", "-licui18n", "-licuuc"',
                '"-l:libicui18n.a", "-l:libicuuc.a", "-l:libicudata.a"'
    end

    ENV["GIT_SHA"] = Utils::Git.get_tar_commit_id(cached_download)
    ENV["RUSTC_BOOTSTRAP"] = "1" # workaround to build with stable rust
    # Nested dep builds run `cmake --build` without `--parallel`, four at a time
    # (the `dep` ninja pool), so each one spawns its own core-count worth of
    # compilers on top of the outer build and Homebrew's job limit is ignored.
    ENV["CMAKE_BUILD_PARALLEL_LEVEL"] = ENV.make_jobs.to_s

    fetch_webkit
    resource("bootstrap").stage("bootstrap")

    if OS.ohos?
      resource("bootstrap-glibc").stage("bootstrap-glibc")
      glibc_loader = Pathname.glob("bootstrap-glibc/**/lib/ld-linux-aarch64.so.1").fetch(0).expand_path
      glibc_lib = glibc_loader.dirname
      bootstrap_bun = Pathname.glob("bootstrap/**/bun").fetch(0).expand_path
      # Bun uses /proc/self/exe as execPath; invoking the loader directly makes it spawn the loader.
      system "patchelf", "--set-interpreter", glibc_loader.to_s, bootstrap_bun.to_s
      # Absolute dependencies avoid leaking LD_LIBRARY_PATH into compiler subprocesses.
      Utils.safe_popen_read("patchelf", "--print-needed", bootstrap_bun.to_s).split.each do |library|
        system "patchelf", "--replace-needed", library, (glibc_lib/library).to_s, bootstrap_bun.to_s
      end
    end

    ENV.prepend_path "PATH", buildpath/"bootstrap"

    args = ["--canary=off"]
    args << "--baseline=on" if Hardware::CPU.intel?
    # Unless it detects CI, bun takes the deployment target from the SDK's major
    # version, so Xcode 27 on macOS 26 would build everything `minos 27.0`.
    args << "--osx-deployment-target=#{MacOS.version}" if OS.mac?
    args << "--abi=ohos" if OS.ohos?

    system "bun", "run", "build:release:local", *args
    bin.install "build/release-local/bun"
    bin.install_symlink bin/"bun" => "bunx"

    bash_completion.install "completions/bun.bash" => "bun"
    fish_completion.install "completions/bun.fish"
    zsh_completion.install "completions/bun.zsh" => "_bun"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/bun --version")

    bun_revision = shell_output("#{bin}/bun --revision")
    refute_match "canary", bun_revision
    refute_match "unknown", bun_revision

    system bin/"bun", "init", "--yes"
    assert_equal "Hello via Bun!", shell_output("#{bin}/bun run index.ts").chomp

    system bin/"bun", "build", "--compile", "--outfile=test", "index.ts"
    assert_equal "Hello via Bun!", shell_output("./test").chomp

    assert_match "< hello bun >", shell_output("#{bin}/bunx cowsay hello bun")

    # Test SQLite API which loads system library on macOS
    (testpath/"db.ts").write <<~TYPESCRIPT
      import { Database } from "bun:sqlite";
      const db = new Database(":memory:");
      db.run("create table students (name text, age integer)");
      db.run("insert into students (name, age) values ('Bob', 14)");
      db.run("insert into students (name, age) values ('Sue', 12)");
      db.run("insert into students (name, age) values ('Tim', 13)");
      const query = db.query("select name from students order by age asc");
      console.log(query.values().flat());
    TYPESCRIPT
    assert_equal '[ "Sue", "Tim", "Bob" ]', shell_output("#{bin}/bun run db.ts").chomp
  end
end

__END__
diff --git a/src/runtime/cli/lint_js.rs b/src/runtime/cli/lint_js.rs
--- a/src/runtime/cli/lint_js.rs
+++ b/src/runtime/cli/lint_js.rs
@@ -409,12 +409,21 @@
 /// Startup state that all VMs share.
-#[derive(Default)]
 struct Start {
     initialize: std::sync::Once,
     /// Set if the run won't have more than a few VMs. Stays unset if a VM starts before the files are known.
     is_for_few: AtomicBool,
     memory: std::sync::OnceLock<usize>,
 }
 
+impl Default for Start {
+    fn default() -> Self {
+        Self {
+            initialize: std::sync::Once::new(),
+            is_for_few: AtomicBool::new(false),
+            memory: std::sync::OnceLock::new(),
+        }
+    }
+}
+
 impl Start {
     /// [`memory_for_engines`]
     fn memory(&self) -> usize {
diff --git a/src/collections/lib.rs b/src/collections/lib.rs
index 57539df..46e4209 100644
--- a/src/collections/lib.rs
+++ b/src/collections/lib.rs
@@ -5,9 +5,10 @@
     adt_const_params,
     unsized_const_params,
     const_cmp,
-    const_trait_impl
+    const_trait_impl,
+    core_intrinsics
 )]
-#![allow(incomplete_features)]
+#![allow(incomplete_features, internal_features)]
 #![warn(unused_must_use)]
 
 pub mod hive_array;
diff --git a/src/collections/multi_array_list.rs b/src/collections/multi_array_list.rs
index fda15fa..3af1d82 100644
--- a/src/collections/multi_array_list.rs
+++ b/src/collections/multi_array_list.rs
@@ -47,7 +47,11 @@
 
 use core::alloc::Layout;
 use core::marker::PhantomData;
-use core::mem::type_info;
+mod type_info {
+    pub(super) const fn of<T: ?Sized>() -> core::any::TypeId {
+        const { core::intrinsics::type_id::<T>() }
+    }
+}
 use core::mem::{ManuallyDrop, MaybeUninit};
 use core::ptr::{self, NonNull};
 use std::alloc::{Allocator, Global};
diff --git a/src/jsc/bindings/JSNodePerformanceHooksHistogram.cpp b/src/jsc/bindings/JSNodePerformanceHooksHistogram.cpp
index 0f72fd6..7ab0c64 100644
--- a/src/jsc/bindings/JSNodePerformanceHooksHistogram.cpp
+++ b/src/jsc/bindings/JSNodePerformanceHooksHistogram.cpp
@@ -172,13 +172,13 @@ int64_t JSNodePerformanceHooksHistogram::getMax() const
 
 double JSNodePerformanceHooksHistogram::getMean() const
 {
-    if (!m_histogramData.histogram) return NAN;
+    if (!m_histogramData.histogram) return std::numeric_limits<double>::quiet_NaN();
     return hdr_mean(m_histogramData.histogram);
 }
 
 double JSNodePerformanceHooksHistogram::getStddev() const
 {
-    if (!m_histogramData.histogram) return NAN;
+    if (!m_histogramData.histogram) return std::numeric_limits<double>::quiet_NaN();
     return hdr_stddev(m_histogramData.histogram);
 }
 
diff --git a/src/jsc/bindings/c-bindings.cpp b/src/jsc/bindings/c-bindings.cpp
index 481ccdd..1ff80f1 100644
--- a/src/jsc/bindings/c-bindings.cpp
+++ b/src/jsc/bindings/c-bindings.cpp
@@ -1143,6 +1143,11 @@ extern "C" const char* BUN_DEFAULT_PATH_FOR_SPAWN = "/usr/bin:/bin";
 #include <os/signpost.h>
 #include "generated_perf_trace_events.h"
 
+// The SDK applies an Apple-clang-only attribute here, unguarded.
+// https://github.com/oven-sh/bun/issues/41141
+#pragma clang diagnostic push
+#pragma clang diagnostic ignored "-Wunknown-attributes"
+
 // The event names have to be compile-time constants.
 // So we trick the compiler into thinking they are by using a macro.
 extern "C" void Bun__signpost_emit(os_log_t log, os_signpost_type_t type, os_signpost_id_t spid, int trace_event_id)
@@ -1160,6 +1165,8 @@ extern "C" void Bun__signpost_emit(os_log_t log, os_signpost_type_t type, os_sig
     }
 }
 
+#pragma clang diagnostic pop
+
 #undef EMIT_SIGNPOST
 #undef FOR_EACH_TRACE_EVENT
