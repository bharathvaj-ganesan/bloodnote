# A template for a tap that may come later. tools/release.sh writes build/bloodnote.rb from it,
# with the version and checksum of the release. In a tap it goes to Casks/bloodnote.rb.
cask "bloodnote" do
  version "0.0.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/bharathvaj-ganesan/bloodnote/releases/download/v#{version}/bloodnote-mac-arm64.zip"
  name "Bloodnote"
  desc "Scratchpad for short-lived notes and quick calculations"
  homepage "https://bharathvaj-ganesan.github.io/bloodnote/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :sequoia

  app "Bloodnote.app"

  uninstall quit: "com.bharathvajganesan.bloodnote"

  # Only `brew uninstall --zap` removes these. The first one holds the notes.
  zap trash: [
    "~/Library/Application Support/Bloodnote",
    "~/Library/Preferences/com.bharathvajganesan.bloodnote.plist",
    "~/Library/Saved Application State/com.bharathvajganesan.bloodnote.savedState",
  ]

  # Drop this once the app is notarised.
  caveats <<~EOS
    Apple has not checked Bloodnote, so your Mac blocks it the first time.
    Open it once, then go to System Settings, Privacy & Security, and choose Open Anyway.
  EOS
end
