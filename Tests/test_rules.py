import json,re,pathlib,sys
p=pathlib.Path(__file__).parent.parent/"Sources"/"rules.json"
if not p.exists():
 print("FAIL: content rules not implemented")
 sys.exit(1)
rules=json.loads(p.read_text())
assert len(rules)>=8
def blocked(url,kind="image"):
 return any(r["action"]["type"]=="block" and kind in r["trigger"]["resource-type"] and re.search(r["trigger"]["url-filter"],url,re.I) for r in rules)
cases=[
("https://example.us1.list-manage.com/track/open.php?u=synthetic&id=test", True),
("https://mailtrack.io/trace/mail/abc.png",True),
("https://email.example.sendgrid.net/wf/open?upn=synthetic",True),
("https://track.customer.io/open/abc",True),
("https://t.sidekickopen.com/s1t/o/abc",True),
("https://track.mixmax.com/api/track/v2/abc",True),
("https://tracking.yesware.com/t/abc",True),
("https://pixel.mailer.example/track/open",False),
("https://example.us1.list-manage.com/images/logo.png",False),
("https://example.com/image.jpg",False),
("https://list-manage.com.evil.example/track/open.php",False),
("https://sendgrid.net/wf/click?u=synthetic",False),
("https://mailtrack.io/logo.png",False),
]
for url,expected in cases:
 assert blocked(url)==expected,(url,expected)
assert not blocked(cases[0][0],"document")
print(f"PASS: {len(cases)+1} URL/resource-type cases; {len(rules)} rules")
