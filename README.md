# PxlQuiet

A small, independent content-blocker extension for Apple Mail on macOS, built using Swift and Apple's public MailKit API. No proprietary executable was decompiled; no private Mail APIs are used.

## v0.1.0

- 12 conservative, locally bundled image URL rules.
- Static image blocking only. Normal images not matching the rules remain available.
- No network permissions, telemetry, account credentials or mailbox access.
- Unknown trackers, click tracking, dynamic message analysis and reports are out of scope.

## Build and installation

Apple Silicon Mac, macOS 14 or newer and Xcode Command Line Tools. Run `bash build.sh`. The output is `build/PxlQuiet.zip`, signed locally ad hoc. Extract to a non-cloud-synced Applications folder, and enable PxlQuiet Blocker in Mail > Settings > Extensions. The app is experimental, not notarized or App Store distributed; do not disable Gatekeeper or Apple's native Mail privacy settings.

`python3 -B Tests/test_rules.py` runs synthetic URL/resource type tests. The build also validates the rule list with WebKit and verifies the local signature.

## Limitations

This is not a comprehensive privacy solution. Remote content can be proxied by the mail provider or Apple. The list is illustrative; custom-domain trackers and click tracking are not comprehensively detected. Keep Mail's built-in protections enabled.

## License

MIT for original PxlQuiet code. See LICENSE. MailKit and macOS are Apple technologies; this project is not affiliated with Apple.
