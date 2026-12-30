# PxlQuiet

A small, independent content-blocker extension for Apple Mail on macOS, built using Swift and Apple's public MailKit API. No proprietary executable was decompiled; no private Mail APIs are used.

## v0.2.0

- 293 local image rules, including a localhost-only diagnostic rule.
- 280 literal patterns representing 215 vendor labels adapted from the BSD-3-Clause legacy MailTrackerBlocker data. Counts are not measured real-world blocking accuracy.
- Static image blocking only. Normal images not matching the rules remain available.
- No network permissions, telemetry, account credentials or mailbox access.
- Unknown trackers, click tracking, dynamic message analysis and reports are out of scope.

## Build and installation

Apple Silicon Mac, macOS 14 or newer and Xcode Command Line Tools. Run `bash build.sh`. The output is `build/PxlQuiet.zip`, signed locally ad hoc. Extract to a non-cloud-synced Applications folder, and enable PxlQuiet Blocker in Mail > Settings > Extensions. The app is experimental, not notarized or App Store distributed; do not disable Gatekeeper or Apple's native Mail privacy settings.

`python3 -B Tests/test_rules.py` runs synthetic URL/resource type tests. Run `python3 -B Tests/test_expanded.py` for expanded coverage. The build also validates the rule list with WebKit and verifies the local signature.

## Limitations

This is not a comprehensive privacy solution. Remote content can be proxied by the mail provider or Apple. The list is conservative; custom-domain trackers and click tracking are not comprehensively detected. Keep Mail's built-in protections enabled.

## License

MIT for original PxlQuiet code. The underlying tracker-pattern data is adapted from legacy MailTrackerBlocker (BSD-3-Clause), which credits Simplify (BSD-3-Clause) and the HEY tracker list (MIT). Third-party notices and terms remain applicable to the adapted data, including generated rules and catalog files; see [LICENSE](LICENSE) and [THIRD_PARTY_LICENSES.txt](Sources/THIRD_PARTY_LICENSES.txt). MailKit and macOS are Apple technologies; this project is not affiliated with Apple.

## Local integration checks

Run `python3 -B Tests/live_test.py` to create a synthetic EML and serve two test images on 127.0.0.1 for at most four minutes. Open the EML in Mail and, if prompted, load remote content only for this synthetic message. If the normal image loads and no request reaches the tracker endpoint, the test passes. No email account, SMTP, or external network service is used. If neither image arrives, the result is inconclusive. The temporary EML and test results are ignored by Git.

Verified on macOS 27.3.1: both releases compiled on Apple Silicon using Command Line Tools, and v0.2 passed 312 synthetic URL/resource checks and a live local Mail fixture (normal image: 1 request; test tracker: 0). This is not a guarantee of all tracker blocking.

## Experimental detector (feature branch only)

Run `bash test_detector.sh` to compile the offline prototype and test against synthetic HTML. Inspect a decoded UTF-8 HTML file you explicitly choose with `build/pxlquiet-inspect Sources/rules.json Sources/catalog.json path/to/decoded.html`. The output is detection counts, not measured network blocks. No raw messages, MIME decoding, Mail integration or report persistence is enabled. See [design review](docs/design-review.md) for risks and release gates.
