cask "dowey" do
  version "1.6.7"
  sha256 "fe6dfc23a0622890e58f61b400f60ce6a50e3bd1ed0ffdb20615e85d02d4090c"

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
