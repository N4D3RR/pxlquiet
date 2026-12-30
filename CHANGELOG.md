# Changelog

Versioning: MAJOR.MINOR.PATCH (SemVer). In the 0.x series, releases are experimental; increment minor for a new compatible capability, patch for a correction, and only tag a release after checks pass.

## 0.5.3 - 2026-12-30
- Public project name PxlQuiet and complete upstream license notices in every historical source release.
- Source-only release; locally built app and extension remain sandboxed and ad-hoc signed.
- No change to production tracker rules or functionality.

## 0.5.2 - 2026-12-30
- Add a static restart reminder to the extension display name (PxlQuiet (riapri Mail)).
- No changes to permissions or rules.

## 0.5.1 - 2026-12-30
- Add persistent quit-and-reopen guidance and the explicit Riapplica blocchi button in the host app.
- Use the public MailKit content-rule reload request, without reloading real messages or automatically quitting Mail.
- No new background service, access permissions or rule changes.

## 0.5.0 - 2026-12-30
- Quarantine 60 whole-host, incomplete-hostname and ambiguous path rules; keep 232 production rules plus a loopback probe.
- Tighten the Constant Contact endpoint boundary; add 34 independent synthetic URL checks.
- Make the live test distinguish enabled/disabled controls and return a failure status when expectations are not met.
- Document a normal Mail restart after installing/updating/re-enabling: toggling alone can leave a stale rendering configuration.
- No new capabilities or access to mail accounts.

## 0.4.0 - 2026-12-30
- Optional 30-day aggregate report for manually recorded inspections.
- Keyed exact-file deduplication, expiry, corrupt-file protection and user-controlled deletion.
- Existing Mail rules and entitlements unchanged.

## 0.3.0 - 2026-12-30
- Offline HTML detector and catalog attribution with explicit suspected-vs-matched counts.
- Optional AppKit EML/HTML inspector with read-only, user-selected file access.
- Bounded common MIME parsing, protected-message bypass and packaged demo.
- No change to the automatic content-blocker rules or its capabilities.

## 0.2.0
- Expanded the initial rule list to 293 rules and retained BSD attribution.
- Added local integration fixture and WebKit validation.

## 0.1.0
- Introduced independent Swift/MailKit content-blocker with 12 local image rules.
