cask "dowey" do
  version "1.6.5"
  sha256 "a1e5118ebfd7ec6a6dc78321ecb6d00eec601e20f1a4d5bfd7c46904e8792990"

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
