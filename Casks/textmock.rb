cask "textmock" do
  version "1.0.22"
  sha256 "92961803f5eb80fd7a9f0178c98414fa3df85c2513271175a7ffe920d7a9330f"

  url "https://textmock.com/downloads/92961803f5eb80fd7a9f0178c98414fa3df85c2513271175a7ffe920d7a9330f/Textmock-#{version}.zip"
  name "Textmock"
  desc "Create iMessage-style conversation mockups"
  homepage "https://textmock.com/"

  disable! date: "2026-12-30", because: :discontinued

  auto_updates true
  depends_on macos: :sonoma

  app "Textmock.app"
  binary "#{appdir}/Textmock.app/Contents/Helpers/textmock"
end
