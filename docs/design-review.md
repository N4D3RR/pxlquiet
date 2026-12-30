# PxlQuiet: adversarial design review

30 December 2026. Scope: v0.2 blocker and proposed detector/report. Production extension remains content-block-only. The feature branch contains an offline analysis tool only.

## Decisions and risk register

| Assumption to challenge | Risk | Decision / acceptance gate |
| --- | --- | --- |
| 293 rules means 293 active trackers | False confidence; 280 patterns from 215 legacy vendor labels, including 27 host-only and 43 very short path prefixes. Vendors change endpoints. | Publish rule and catalog counts only. Review broad entries against synthetic legitimate-image cases and public evidence before public release; prefer narrow endpoint rules. Never describe a rule match as a verified tracking event. |
| A passing Mail test proves full protection | One loopback fixture demonstrates one prevented request while another loaded. It doesn't establish recall, Apple proxy traffic, or iOS coverage. Generated matching cases show consistency, not independent efficacy. | Keep Apple Mail Privacy Protection enabled. Repeat test with blocker on/off using only a synthetic message and controlled server; add independent fixtures, proxy cases, and measure false positives and true negatives. |
| Unknown 1x1 image equals tracking | Spacers, transparent layout and legitimate images can be tiny; trackers can be large, hidden, CSS backgrounds or use srcset and custom domains. | Classify as **suspected** only when both dimensions are explicitly 0/1; exclude obvious spacers, inline/cid and non-HTTP resources. Do not remove or block unknowns automatically yet. |
| Parse email HTML with regex | HTML is malformed, encoded and hostile; regex can misparse quoted attributes, comments or duplicate tags. Raw MIME is not HTML. | Use system libxml2 tolerant HTML parser with no network, no rendering, input/node/image caps, URL bounds and tests. Accept only decoded UTF-8 HTML explicitly chosen for the offline tool. No MIME extraction or rewriting until using a tested MIME parser and demonstrating byte preservation. |
| Dynamic block plus statistics has no extra access | MEContentBlocker supplies rules only, without an actual per-request blocking callback; its rendering-time rules don't observe Apple's background privacy proxy. | Count catalog matches/suspected elements, not requests blocked. No capture, background network monitoring or email database access. |
| A security extension is just another content blocker | MEMessageSecurityHandler participates in inbound decoding and outbound signing/encryption. Mail can decode repeatedly, and the active security extension affects other security tools. Altering raw MIME can break signed/encrypted messages and attachments. | Do not install/enable a security handler at this stage. Prefer optional per-message warning with original data unchanged if the public API supports safe fallback. Test signed/encrypted MIME, rendering, attachments, sending and compatibility in isolated synthetic setup. If safety cannot be established, retain block-only + manual inspector. |
| A 30-day report must store email metadata | Email addresses, subjects, IDs or tracking URLs are personal data; duplication on repeated decode inflates results. | Future report retains only local per-day aggregated matched-vendor labels and suspected counts. No message bodies, URLs, subject, sender, IP, network. Opt-in and clear/delete function; 30-day expiry. Dedup needs a privacy-preserving strategy and explicit disclosure; App Group and signing compatibility must be verified before cross-process storage. |
| Link cleaning is harmless | Removing query parameters can break login, signed URLs, ticket and unsubscribe links. | No automatic URL rewriting or redirect resolution. If added, offer user-initiated preview/copy with minimal safe rules; preserve signed, unknown and unsubscribe links. |
| Small app means cheap runtime | Code size is not memory or CPU usage. Per-message matching over hundreds of patterns can delay Mail. | Bound inputs to 2 MB, 50k nodes, 2k images, 8192-byte URL; stop early and report incomplete; benchmark on synthetic inputs. Avoid extra always-running processes, dependencies and network calls. |
| Local build proves App Store/public release compliance | Ad-hoc signing on one Mac is not notarization, developer signing, review or license clearance. Legacy list provenance includes contributions referenced by upstream. | No public repo or distribution until checking source/license provenance (including referenced third-party list), name/trademark, Apple developer/distribution requirements and security/privacy disclosure. Preserve BSD notice for adapted data; MIT applies only to original PxlQuiet code. |

## Phase 3 acceptance criteria

1. Offline detector consumes bounded decoded UTF-8 HTML supplied explicitly by the caller, without mail accounts, filesystem enumeration, persistence or network requests. It does not render or execute HTML.
2. Catalog matches and heuristic suspicions are separate. Output contains only counts and labels from the catalog, and an incomplete flag. No raw tracker URLs are returned.
3. Reject non-HTTP, credential-bearing URLs; ignore inert script/style/template subtrees. Test malformed tags, entity decoding, protocol relative URLs, spoofed domains, styles, spacers, deduplication and caps.
4. Production v0.2 remains unchanged; no app install, no security handler, no Mail setting changes.
5. Next integration go/no-go: safe MIME parsing with signed/encrypted bypass and preservation; benchmark per-message performance; user approves local analysis scope; use an opt-in analysis mode only, test against synthetic messages before regular use. If no safe integration, do not sacrifice core privacy or message integrity for feature parity.

## Sources: platform constraints

- Apple MailKit content-blocker API: https://developer.apple.com/documentation/mailkit/mecontentblocker
- Apple decoder: https://developer.apple.com/documentation/mailkit/memessagedecoder/decodedmessage(formessagedata:)
- Apple message security handler: https://developer.apple.com/documentation/mailkit/memessagesecurityhandler
- Apple encoder: https://developer.apple.com/documentation/mailkit/memessageencoder
- Apple Mail Privacy Protection and background content download: https://support.apple.com/en-euro/guide/mail/mlhlp1205/mac
- Upstream tracker list attribution: Sources/THIRD_PARTY_LICENSES.txt

## Phase 3 implementation outcome

The optional path is a user-selected read-only .eml/.html file inspector. It analyzes supported decoded HTML from a bounded MIME message without returning or storing body, sender, subject or URLs. The parser refuses recognized signed/encrypted MIME, ambiguous multiple HTML bodies, attachments, unsupported transfer encodings/charsets, malformed input and size/depth limits. It does not claim complete MIME coverage. The host app alone obtains read-only access to explicitly selected files; the content-blocker extension remains unchanged. This provides a useful detection report without enabling a Message Security handler. Future automatic integration remains a separate go/no-go decision.

## Phase 4 outcome: opt-in manual report

The report is intentionally not an automatic inbox-wide log. It stores only aggregate UTC day counters and vendor labels, plus a local keyed HMAC of raw selected file bytes for 30-day deduplication. The HMAC is pseudonymous; exports that change bytes can count separately. No raw email or identifier metadata is stored. Expiration occurs on app open/use; no background process, network permission, App Group, or message security handler is added. A corrupted report is not silently reset, and a visible erase action removes the report and key. The sandboxed host's additional file permission remains user-selected read-only. Report tests use synthetic data and temporary files, never the active user report.

## Phase 5: reliability and rendering controls

Reviewed all 280 legacy catalog patterns for URL scope; 60 are quarantined by deterministic criteria, including whole-host matches without independent proof of exclusive tracking, incomplete hostnames, general redirect paths, API paths and image libraries. The generator retains the original inputs and records a reason per quarantined row. This is a conservative scope review, not live verification of 280 vendor endpoints. The 220 retained legacy patterns and 12 starter rules (one tightened) remain hypotheses; short explicit tracking paths such as `/o/` and `/I0/` remain for compatibility. Quarantine may increase false negatives. The 34 new invented URL cases demonstrate potential false positives without contacting those domains, and test that known fixture matches and link navigation remain unchanged.

A/B test of 0.4.0 in Apple Mail, macOS 27.3.1, 30 December 2026: enabled normal=1, tracker=0; disabled normal=1, tracker=1; restored enabled status immediately. Only a local synthetic EML, unique nonce and loopback server were used. No mail account was read or modified, no native privacy settings changed.

Apple [MEContentBlocker](https://developer.apple.com/documentation/mailkit/mecontentblocker) applies at display time; [Mail Privacy Protection](https://support.apple.com/en-euro/guide/mail/mlhlp1205/mac) may privately prefetch content on receipt. The local EML test does not exercise that remote pipeline. Retain native protection; never equate the local rendering result with prevention of all tracking. AWS [SES tracking documentation](https://docs.aws.amazon.com/ses/latest/dg/configure-custom-open-click-domains.html) identifies the awstrack.me tracking domains and explains custom domains; it does not certify every retained URL path.

### v0.5 actual Apple Mail test

| State | Ordinary image | Logo | Tracker | Result |
|---|---:|---:|---:|---|
| Enabled, registered version 0.5.0 | 1 | 1 | 0 | pass |
| Disabled | 1 | 1 | 1 | pass (positive control) |
| Re-enabled without restarting Mail | 1 | 1 | 1 | fail |
| Re-enabled, delayed retry | 1 | 1 | 1 | fail |
| Re-enabled, normal quit and reopen | 1 | 1 | 0 | pass |

The enabled registration flag alone was not sufficient: Mail retained a stale rendering configuration after toggling the extension. The installation/re-enable instructions now explicitly require a normal Mail restart. PxlQuiet 0.5.0 was left enabled, tested after restart. The 34 new URL checks and all existing unit/MIME/report checks, WebKit compilation, signature verification and packaged host self-test passed. No native Mail privacy setting was changed. Do not claim that the extension blocks Apple's remote prefetches, or that the synthetic image URLs establish current provider endpoint coverage.

### v0.5.1 restart guidance

Apple's public `MEExtensionManager.reloadContentBlocker(withIdentifier:completionHandler:)` requests a content-rule reload; the SDK header says Mail may throttle it. The host displays an explicit normal quit-and-reopen warning on launch and on the Riapplica blocchi button. The button requests reload but does not claim that it succeeded, and never invokes `reloadVisibleMessages`. No documented enable/disable callback is exposed to the host, so the app does not claim to intercept Mail Settings toggles or present notifications while the host is closed. No background watcher, private API, database access or new entitlement.

Actual 0.5.1 local Mail rendering check after update: initial launch inconclusive (0/0/0); once Mail had started, a fresh synthetic EML returned normal=1, logo=1, tracker=0. Production rules byte-for-byte unchanged. No native Mail privacy settings were changed.

### v0.5.2 Mail Settings label and remote privacy experiment

The extension's public bundle display name is now `PxlQuiet (riapri Mail)` and the registered PlugInKit display and short names both reflect it. The checkbox remains owned by Mail; no public toggle event or custom dialog is available in that Settings pane. The release preserves all 232 production rules and original entitlements. Restored clean bundle verified byte-for-byte against the repository and passed the local synthetic Mail rendering test (normal=1, logo=1, tracker=0) following a normal restart.

A separately signed experimental bundle added one exact HTTPS URL rule for the A tracker and a localhost calibration rule. Its calibration deliberately blocked the synthetic logo while loading the normal image, showing that the experimental rules were applied. A temporary HTTPS origin was verified reachable. Two unique synthetic self-addressed Gmail messages (A: only tracker URL blocked by experimental rule; B: both URLs unmatched) were sent with owner approval. Both were confirmed unread after monitoring. Each of the four resources was fetched within seconds of delivery. All four observed source IPs fell inside Google's published `goog.json` ranges, not the tested Apple-published relay ranges; their user agents were Chrome-like. Source labels are not service identity; these observations are consistent with a provider-side scanner/proxy and do not establish an Apple Mail Privacy Protection prefetch. The Mac's separate health request did not share those source addresses. The user confirmed Protect Mail Activity was switched on but saw Mail's warning that remote content was loaded using the current VPN configuration. Apple's support documentation says this fallback uses the VPN rather than Mail Privacy Protection. Default Mac route was the studio Ethernet interface, with no configured VPN service visible; a network-side VPN or filter could not be established. Outcome: **inconclusive for Apple MPP**. Do not equate the Google-network requests with Apple's prefetch. Repeat only on a verified MPP-capable network with fresh approved messages and verified relay-source positive controls. No Apple privacy settings changed.

The experimental rules were never committed, and the clean release was restored. The temporary Site was made owner-private immediately after the experiment. No email identifiers, addresses, public probe URLs, individual source IPs or log records are included in this repository. Sources: https://support.apple.com/en-us/102289 ; https://www.apple.com/legal/privacy/data/en/mail-privacy-protection/ ; https://www.gstatic.com/ipranges/goog.json ; https://mask-api.icloud.com/egress-ip-ranges.csv.
