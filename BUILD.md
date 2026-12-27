# Build and validate
App Store display name: Wholewren AI Guide 
Bundle ID: com.wholewren.aiguide — 1.0.0 (1).
Run `python3 tools/assets.py` before building. Start web locally with `python3 -m http.server 8080 --directory web`. Install Playwright with `pip install playwright` and its Chromium browser; run `python tests/test_web.py`. 
The native iOS project stages all content inside the binary, uses original icon assets, native local reminders and sharing. Build with Xcode 26 or later, XcodeGen, `bash ios/build.sh simulator`. Archive with an authorized signing team. Export App Store distribution IPA from Xcode Organizer or xcodebuild -exportArchive using authorized credentials. Do not use a simulator app as a Transporter build.
