class Eventpp < Formula
  desc "Event Dispatcher and callback list for C++"
  homepage "https://github.com/wqking/eventpp"
  url "https://github.com/wqking/eventpp/archive/refs/tags/v0.1.3.tar.gz"
  sha256 "d87aba67223fd9aced2ba55eb82bd534007e43e1b919106a53fcd3070fa125ea"
  license "Apache-2.0"

  bottle do
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_ohos: "bc005cc40e4c290a051a8896a7f5cedb8ed3f402c05a01763e8c148dbd655a02"
  end

  depends_on "cmake" => :build

  deny_network_access!

  def install
    system "cmake", "-S", ".", "-B", "build", *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  test do
    (testpath/"test.cpp").write <<~CPP
      #include <eventpp/eventdispatcher.h>
      #include <iostream>

      int main() {
        eventpp::EventDispatcher<int, void (const std::string &, const bool)> dispatcher;
        dispatcher.appendListener(3, [](const std::string & s, const bool b) {
          std::cout << std::boolalpha << "Got event 3, s is " << s << " b is " << b << std::endl;
        });
        dispatcher.appendListener(5, [](std::string s, int b) {
          std::cout << std::boolalpha << "Got event 5, s is " << s << " b is " << b << std::endl;
        });
        dispatcher.appendListener(5, [](const std::string & s, const bool b) {
          std::cout << std::boolalpha << "Got another event 5, s is " << s << " b is " << b << std::endl;
        });
        dispatcher.dispatch(3, "Hello", true);
        dispatcher.dispatch(5, "World", false);
      }
    CPP

    system ENV.cxx, "-std=c++11", "test.cpp", "-o", "test"
    assert_equal <<~EOS, shell_output("./test")
      Got event 3, s is Hello b is true
      Got event 5, s is World b is 0
      Got another event 5, s is World b is false
    EOS
  end
end
