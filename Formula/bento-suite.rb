class BentoSuite < Formula
  desc "Independent macOS utilities for apps, windows, clipboard and menu bar"
  homepage "https://github.com/benschreiberca/Bento"
  url "https://github.com/benschreiberca/Bento/archive/refs/tags/v2.0.0.tar.gz"
  version "2.0.0"
  sha256 "53affdd8978e4a6e4b4ff6019eadbe9071042fc773a011797c8b2e266254ba8d"
  license "MIT"

  depends_on macos: :sonoma

  def install
    ENV["CLANG_MODULE_CACHE_PATH"] = buildpath/".build/module-cache"
    system "/bin/zsh", "build-suite.sh"
    libexec.install Dir[".build/Bento Suite/*.app"]
    (bin/"bento-suite").write <<~SH
      #!/bin/sh
      exec /usr/bin/open "#{opt_libexec}/Bento.app"
    SH
  end

  def caveats
    <<~EOS
      Run bento-suite to open the launcher.
      Keep all five utilities together. For Finder access, link the folder once:
        ln -s "#{opt_libexec}" "$HOME/Applications/Bento Suite"
      Quit other copies before using this installation. MCP is opt-in per app.
    EOS
  end

  test do
    %w[Bento BentoClean BentoBar BentoClip BentoSnap].each do |name|
      app = libexec/"#{name}.app"
      system "/usr/bin/codesign", "--verify", "--strict", "--deep", app
      bridge = app/"Contents/MacOS/#{name.downcase}-mcp"
      request = '{"jsonrpc":"2.0","id":1,"method":"tools/list"}'
      assert_match "#{name.downcase}_status", pipe_output(bridge.to_s, request + "\n", 0)
    end
  end
end
