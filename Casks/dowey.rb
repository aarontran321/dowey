cask "dowey" do
  version "1.6.6"
  sha256 "4344b6a9df88f66ffa2c3c9cdb76ecc1faa6df881d1e5618180903374c2130d9"

  url "https://github.com/aarontran321/dowey/releases/download/v#{version}/Dowey-#{version}.zip"
  name "Dowey"
  desc "Window snapper driven by the Globe key"
  homepage "https://github.com/aarontran321/dowey"

  auto_updates true
  depends_on macos: :ventura

  app "Dowey.app"

  uninstall quit: "com.aaron.dowey"

  zap trash: [
    "~/Library/Caches/com.aaron.dowey",
    "~/Library/Preferences/com.aaron.dowey.plist",
  ]
end
