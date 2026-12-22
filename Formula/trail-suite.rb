class TrailSuite < Formula
  desc "Independent macOS utilities for apps, windows, clipboard and menu bar"
  homepage "https://github.com/benschreiberca/AppTrail"
  url "https://github.com/benschreiberca/AppTrail/archive/refs/tags/trail-v1.0.0.tar.gz"
  version "1.0.0"
  sha256 "712eb436927eb6c52816b26b2c278aafa9a97c97757a821042a08af183805b27"
  license "MIT"

  depends_on macos: :sonoma

  def install
    ENV["CLANG_MODULE_CACHE_PATH"] = buildpath/".build/module-cache"
    system "/bin/zsh", "build-suite.sh"
    libexec.install Dir[".build/Trail Suite/*.app"]
    (bin/"trail-suite").write <<~SH
      #!/bin/sh
      exec /usr/bin/open "#{opt_libexec}/Trail.app"
    SH
  end

  def caveats
    <<~EOS
      Run trail-suite to open the launcher.
      Keep all five utilities together. For Finder access, link the folder once:
        ln -s "#{opt_libexec}" "$HOME/Applications/Trail Suite"
      Quit other copies before using this installation. MCP is opt-in per app.
    EOS
  end

  test do
    %w[Trail AppTrail BarTrail ClipTrail WindowTrail].each do |name|
      app = libexec/"#{name}.app"
      system "/usr/bin/codesign", "--verify", "--strict", "--deep", app
      bridge = app/"Contents/MacOS/#{name.downcase}-mcp"
      request = '{"jsonrpc":"2.0","id":1,"method":"tools/list"}'
      assert_match "#{name.downcase}_status", pipe_output(bridge.to_s, request + "\n", 0)
    end
  end
end
