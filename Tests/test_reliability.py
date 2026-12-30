"""Independent, explicitly synthetic regression inputs. No network calls."""
import json, pathlib, re
root=pathlib.Path(__file__).parent.parent
rules=json.loads((root/'Sources/rules.json').read_text())

def blocked(url, kind='image'):
    return any(kind in rule['trigger']['resource-type'] and re.search(rule['trigger']['url-filter'],url,re.I) for rule in rules)

# These are invented plausible image paths, not claims about live provider URLs.
allowed=[
    'https://track.mixmax.com/assets/logo.png',
    'https://tracking.cirrusinsight.com/logo.png',
    'https://t.info.adobesystems.com/images/banner.jpg',
    'https://web.frontapp.com/api/images/avatar.png',
    'https://enews.zdnet.com/imagelibrary/banner.jpg',
    'https://app.cyberimpact.com/footer-image',
    'https://upgrade.plusgrade.com/offer/hero.jpg',
    'https://mailcastr.com/image/logo.png',
    'https://dropbox.com/l/logo.png',
    'https://cuenote.jp/c/banner.jpg',
    'https://sjv.io/i/logo.png',
    'https://pardot.com/r/hero.jpg',
    'https://en25.com/e/banner.jpg',
    'https://help.linkedin.com/rd/logo.png',
    'https://mail.payback.in/images/logo.png',
    'https://www.constantcontact.com/email/tracking-assets/logo.png',
    'https://github.com.evil.example/notifications/beacon/x.gif',
    'https://github.com/images/logo.png',
]
for url in allowed:
    assert not blocked(url), f'potential false positive: {url}'

tracking=[
    'https://github.com/notifications/beacon/a.gif',
    'https://app.ashbyhq.com/api/beacon/email-read/abc',
    'https://email.example.sendgrid.net/wf/open?upn=synthetic',
    'https://r.us-east-1.awstrack.me/I0/abc',
    'https://track.mixmax.com/api/track/v2/abc',
    'https://www.constantcontact.com/email/track?synthetic=1',
    'https://substack.com/o/abc',
    'https://email.unsplash.com/o/abc',
]
for url in tracking:
    assert blocked(url), f'missing targeted rule: {url}'
    assert not blocked(url,'document'), f'blocked navigation: {url}'
print(f'PASS: {len(allowed)+2*len(tracking)} independent reliability checks')
