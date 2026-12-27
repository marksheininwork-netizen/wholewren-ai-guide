# Wholewren AI Guide · iOS

Native SwiftUI shell for the bundled curriculum, iOS 16+. Bundle ID `com.wholewren.aiguide`; 1.0.0 (1). Requires Xcode 26+ with iOS 26+ SDK for current App Store uploads ([Apple requirements](https://developer.apple.com/support/upcoming-requirements/)). This app takes no login and makes no network request for lessons. It adds a system share sheet and an explicitly opt-in, local daily reminder. Nothing sends users' lesson input to a server. Reminders require iOS notification permission and can be canceled in the app. Sharing opens a system confirmation; it never sends on its own.

## Build on an authorized Mac

Install XcodeGen (free, `brew install xcodegen`), then run:

```sh
xcodebuild -version
xcodebuild -showsdks
cd ios
bash build.sh simulator
```

The project is regenerated from project.yml; no CocoaPods or Swift packages are needed. Staging bundles checked-in HTML/CSS/JS/images under a private app scheme, adds a strict network-blocking CSP, and adds the 1024px original app icon. This script never uses a remote web URL for lessons. The UI can request native share with `window.webkit?.messageHandlers?.nativeShare?.postMessage('shareGuide')`; the native shell only shares a fixed public URL. Top-level web navigation and bridge messages from remote pages are denied. Review asset paths and that no web scripts require network, service workers, or remote-origin authentication when integrating.

Once Simulator is booted, run `xcrun simctl install booted DerivedData/Build/Products/Debug-iphonesimulator/AIEverydayLab.app` and `xcrun simctl launch booted com.wholewren.aiguide`. End-to-end acceptance: all learning routes on fresh install in airplane mode, progress across app quit/reopen, 320pt/iPad layouts, VoiceOver, largest Dynamic Type, reduced motion, near/far lessons, share without auto-send, and allow/deny/remove reminder. Test pure-native and web paths separately; loading the initial page alone does not pass. Check landscape and devices with a home indicator. An unsigned simulator app is not a distribution build.

## Signing and archive

On the approved Mac with valid Apple Distribution signing and already authorized app/team, run `APPLE_TEAM_ID=<approved-team-id> bash build.sh archive`. Select the resulting build/AIEverydayLab.xcarchive in Organizer, then use Distribute App > App Store Connect > Export. Export only; don't upload. Inspect the signed archive or exported IPA for team, bundle ID, version, deployment target, arm64, and entitlements before handing it back. No signing assets are created or included here. On an existing approved macOS CI runner, invoke the same simulator command, with `DEVELOPER_DIR` pointing at its Xcode 26 installation. Do not enable paid hosted minutes or store signing keys in the repository.

Privacy manifest states no tracking or developer collection and no direct required-reason APIs. Recheck those declarations, iOS WebKit storage behavior, Local Network traffic, and App Store privacy answers against the final bundled assets and a device build before release.
