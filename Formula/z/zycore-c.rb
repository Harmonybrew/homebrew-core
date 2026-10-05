class ZycoreC < Formula
  desc "Zyan Core Library for C"
  homepage "https://github.com/zyantific/zycore-c"
  url "https://github.com/zyantific/zycore-c/archive/refs/tags/v1.5.2.tar.gz"
  sha256 "943f91eb9ab2a8cc01ab9f8b785e769a273502071e0ee8011cdfcaad93947cec"
  license "MIT"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "ece6eed9188e322f8dcbbc0e7b3ef9975b45b61472043989f557b8f8bf407fdd"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    system "cmake", "-S", ".", "-B", "build", "-DZYCORE_BUILD_SHARED_LIB=ON", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.c").write <<~C
      #include <stdio.h>
      #include <stdlib.h>
      #include <Zycore/Status.h>
      #include <Zycore/String.h>

      static ZyanStatus TestDynamic(void) {
        ZyanString string;
        ZYAN_CHECK(ZyanStringInit(&string, 10));

        ZyanStringView view1 = ZYAN_DEFINE_STRING_VIEW("Hello World!");
        ZYAN_CHECK(ZyanStringAppend(&string, &view1));

        const char* cstring;
        ZYAN_CHECK(ZyanStringGetData(&string, &cstring));
        printf("%s", cstring);

        return ZyanStringDestroy(&string);
      }

      int main(void) {
        if (!ZYAN_SUCCESS(TestDynamic())) {
          return EXIT_FAILURE;
        }
        return EXIT_SUCCESS;
      }
    C

    system ENV.cc, "test.c", "-o", "test", "-L#{lib}", "-lZycore"
    assert_equal "Hello World!", shell_output("./test")
  end
end
