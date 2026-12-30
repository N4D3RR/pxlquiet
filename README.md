# PxlQuiet

Independent local tracker protection for Apple Mail on macOS, built using Swift and Apple's public MailKit API. No proprietary executable was decompiled; no private Mail APIs are used.

## v0.5.3

- Automatic content blocking: 233 bundled image URL rules (232 production rules and one localhost-only diagnostic), including 220 adapted patterns from 181 legacy vendor labels. 60 broad or ambiguous patterns are quarantined in `Sources/quarantined-patterns.json`. This deliberately trades some coverage for reduced potential false positives; the remaining endpoints are not all independently validated.
- Optional file inspector: choose a local `.eml` or decoded UTF-8 `.html` in the host app. It reports matches with catalog rules, possible tiny tracking pixels, and associated catalog labels. It does not modify the source file, connect to the network, automatically access the inbox. Explicitly choosing Record stores local aggregate counts for the 30-day report.
- Bounded read-only MIME decoder supports common encoded HTML bodies and multipart alternative/mixed/related, but skips recognized signed/encrypted MIME, HTML attachments, ambiguous, malformed, oversized or unsupported input.
- The host app has sandboxed read-only access to user-selected files. The Mail extension retains its existing sandbox and content-blocker capability only. The optional inspector does not replace Mail's security handler.

Counts are not measured real-world blocking accuracy. Our privacy goal takes precedence over replicating every feature of other products. There is no automatic rewriting of messages, click tracking removal, unknown tracker blocking or inbox-wide reporting. The 30-day report covers explicitly recorded manual inspections only, not blocked network requests.

## Release history

Before public release, the private development history was normalized to use the current project name and to include complete upstream license notices in the historical source versions. Commit IDs changed, while the original chronology, author metadata, tags and version numbers were retained. Historical live Mail observations were made on the private prototype before the name normalization; they establish its rendering behavior, not a new live integration test of the renamed app. No proprietary executable was copied or decompiled.

## Build and installation

Apple Silicon Mac, macOS 14+ and the Command Line Tools. Run `bash build.sh`. Output: `build/PxlQuiet.zip`, signed locally ad hoc. Extract to a non-cloud-synced Applications folder, and enable PxlQuiet Blocker in Mail > Settings > Extensions. Open PxlQuiet itself to use the manual inspector or its embedded synthetic demo. Do not disable Gatekeeper or native Mail privacy settings. After installing, updating or re-enabling PxlQuiet, quit Mail normally and reopen it: the rendering configuration can remain stale while Mail is running. The extension display name is `PxlQuiet (riapri Mail)` so the reminder can appear directly in Mail Settings > Extensions. The host app also displays this instruction and provides **Riapplica blocchi…**, which asks MailKit to reload the extension content rules and explicitly requires a Mail restart; it does not force quit Mail or reload visible messages. MailKit does not expose a documented extension enable/disable notification to the host app, so PxlQuiet cannot promise an automatic popup at the moment the user toggles the checkbox in Mail Settings when the host is closed.

The build runs static URL tests, expanded catalog tests, independent synthetic reliability cases, WebKit compilation, offline detector tests, MIME safety tests, local report tests, local code signature verification and the packaged app self-test. Use `bash test_detector.sh` for the offline HTML detector only.

## Privacy and limitations

Only images matching local rules are automatically blocked by Mail at rendering time. Apple or the mail provider may proxy remote content separately. A small or hidden image is not necessarily a tracker. Counts identify catalog matches and hypotheses, not actual blocked requests. Manual inspection skips recognized protected formats rather than falsely reporting safety, and may not recognize every MIME format. No data leaves the app; do not enable extra Mail security capabilities for feature parity.

## Local report (opt-in)

After inspecting a supported file, choose Record in the report. The host app stores aggregate UTC daily counts and a keyed HMAC-SHA256 fingerprint for exact-byte deduplication (a local pseudonym, not anonymity). Re-exported files with changed bytes may be counted separately. No message bodies, URLs, paths, senders, subjects or header identifiers are stored. No incomplete or protected message is recorded; built-in demo is not recorded. Counts cover only the last 30 UTC calendar days, with expiry applied at app open/report use; the application does not run a background service. Use Report > Erase report to remove counts and the deduplication key. The data file remains in the host app sandbox and is not synced by the application. No app group, networking or extra system permission required.

## License

MIT for original PxlQuiet code. The underlying tracker-pattern data is adapted from legacy MailTrackerBlocker (BSD-3-Clause), which credits Simplify (BSD-3-Clause) and the HEY tracker list (MIT). Third-party notices and terms remain applicable to the adapted data, including generated rules and catalog files; see [LICENSE](LICENSE) and [THIRD_PARTY_LICENSES.txt](Sources/THIRD_PARTY_LICENSES.txt). MailKit and macOS are Apple technologies; this project is not affiliated with Apple. The repository distributes source code only. Locally built archives are ad-hoc signed, not Developer ID signed or notarized. Do not treat them as ready-to-distribute binaries. PxlQuiet uses new app and extension identifiers. If you have an earlier private prototype installed, disable its extension before enabling PxlQuiet. Its optional local report stays in its original sandbox; migration is not automatic.

## Local integration checks

Run `python3 -B Tests/live_test.py` to create a synthetic EML and serve three test images (normal image, logo and tracking pixel) on 127.0.0.1 for at most four minutes. Open the EML in Mail and, if prompted, load remote content only for this synthetic message. If the normal image and logo load and no request reaches the tracker endpoint, the enabled control passes. No email account, SMTP, or external network service is used. If either legitimate image is missing, the result is inconclusive.

For a disabled-extension control, use `python3 -B Tests/live_test.py --expect allowed --timeout 30` and restore the extension immediately afterward, then quit and reopen Mail. A passing disabled control requires all three requests. Keep Apple Mail Privacy Protection unchanged.

v0.4 verified on macOS 27.3.1: enabled normal 1, tracker 0; disabled normal 1, tracker 1. v0.5 verified: enabled normal=1, logo=1, tracker=0; disabled 1/1/1. Immediate re-enable AND a delayed retry still produced 1/1/1; a normal quit and reopen restored 1/1/0. Mail was left running with the extension enabled. These are local rendering tests, not tests of Apple proxy traffic. The manual inspector's embedded demo is tested by the build using the actual packaged executable; expected one catalog match and one suspected pixel. See [design review](docs/design-review.md) and [changelog](CHANGELOG.md).

The separate remote prefetch experiment was inconclusive for Apple Mail Privacy Protection: the observed pre-open hits were in Google-published IP ranges, and Mail reported VPN-based remote content loading. See the [design review](docs/design-review.md). Native privacy protection remains unchanged.
