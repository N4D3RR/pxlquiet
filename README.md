# PxlQuiet

Independent local tracker protection for Apple Mail on macOS, built using Swift and Apple's public MailKit API. No proprietary executable was decompiled; no private Mail APIs are used.

## v0.4.0 (candidate)

- Automatic content blocking remains the same as v0.2: 293 bundled image URL rules, including a localhost-only diagnostic rule. 280 patterns from 215 vendor labels adapted from the BSD-3-Clause legacy tracker list.
- Optional file inspector: choose a local `.eml` or decoded UTF-8 `.html` in the host app. It reports matches with catalog rules, possible tiny tracking pixels, and associated catalog labels. It does not modify the source file, connect to the network, automatically access the inbox. Explicitly choosing Record stores local aggregate counts for the 30-day report.
- Bounded read-only MIME decoder supports common encoded HTML bodies and multipart alternative/mixed/related, but skips recognized signed/encrypted MIME, HTML attachments, ambiguous, malformed, oversized or unsupported input.
- The host app has sandboxed read-only access to user-selected files. The Mail extension retains its existing sandbox and content-blocker capability only. The optional inspector does not replace Mail's security handler.

Counts are not measured real-world blocking accuracy. Our privacy goal takes precedence over replicating every feature of other products. There is no automatic rewriting of messages, click tracking removal, unknown tracker blocking or inbox-wide reporting. The 30-day report covers explicitly recorded manual inspections only, not blocked network requests.

## Build and installation

Apple Silicon Mac, macOS 14+ and the Command Line Tools. Run `bash build.sh`. Output: `build/PxlQuiet.zip`, signed locally ad hoc. Extract to a non-cloud-synced Applications folder, and enable PxlQuiet Blocker in Mail > Settings > Extensions. Open PxlQuiet itself to use the manual inspector or its embedded synthetic demo. Do not disable Gatekeeper or native Mail privacy settings.

The build runs static URL tests, expanded catalog tests, WebKit compilation, offline detector tests, MIME safety tests, local report tests, local code signature verification and the packaged app self-test. Use `bash test_detector.sh` for the offline HTML detector only.

## Privacy and limitations

Only images matching local rules are automatically blocked by Mail at rendering time. Apple or the mail provider may proxy remote content separately. A small or hidden image is not necessarily a tracker. Counts identify catalog matches and hypotheses, not actual blocked requests. Manual inspection skips recognized protected formats rather than falsely reporting safety, and may not recognize every MIME format. No data leaves the app; do not enable extra Mail security capabilities for feature parity.

## Local report (opt-in)

After inspecting a supported file, choose Record in the report. The host app stores aggregate UTC daily counts and a keyed HMAC-SHA256 fingerprint for exact-byte deduplication (a local pseudonym, not anonymity). Re-exported files with changed bytes may be counted separately. No message bodies, URLs, paths, senders, subjects or header identifiers are stored. No incomplete or protected message is recorded; built-in demo is not recorded. Counts cover only the last 30 UTC calendar days, with expiry applied at app open/report use; the application does not run a background service. Use Report > Erase report to remove counts and the deduplication key. The data file remains in the host app sandbox and is not synced by the application. No app group, networking or extra system permission required.

## License

MIT for original PxlQuiet code. The underlying tracker-pattern data is adapted from legacy MailTrackerBlocker (BSD-3-Clause), which credits Simplify (BSD-3-Clause) and the HEY tracker list (MIT). Third-party notices and terms remain applicable to the adapted data, including generated rules and catalog files; see [LICENSE](LICENSE) and [THIRD_PARTY_LICENSES.txt](Sources/THIRD_PARTY_LICENSES.txt). MailKit and macOS are Apple technologies; this project is not affiliated with Apple. Public distribution is pending verification.

## Local integration checks

Run `python3 -B Tests/live_test.py` to create a synthetic EML and serve two test images on 127.0.0.1 for at most four minutes. Open the EML in Mail and, if prompted, load remote content only for this synthetic message. If the normal image loads and no request reaches the tracker endpoint, the test passes. No email account, SMTP, or external network service is used. If neither image arrives, the result is inconclusive.

v0.2 verified on macOS 27.3.1: normal image 1 request; test tracker 0. The v0.3 rules are unchanged. The manual inspector's embedded demo is tested by the build using the actual packaged executable; expected one catalog match and one suspected pixel. See [design review](docs/design-review.md) and [changelog](CHANGELOG.md).
