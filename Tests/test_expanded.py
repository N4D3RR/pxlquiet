
import json,re,pathlib,sys
root=pathlib.Path(__file__).parent.parent
rules=json.loads((root/"Sources/rules.json").read_text())
assert len(rules)>200, "expected expanded list of more than 200 conservative rules"
def blocked(url,kind="image"):
 return any(r["action"]["type"]=="block" and kind in r["trigger"]["resource-type"] and re.search(r["trigger"]["url-filter"],url,re.I) for r in rules)
for url in [
 "https://github.com/notifications/beacon/x.gif",
 "https://app.ashbyhq.com/api/beacon/email-read/abc",
 "https://x.awstrack.me/I0/abc",
 "https://email.unsplash.com/o/abc",
 "https://substack.com/o/abc",
 "http://127.0.0.1:18764/pxlquiet-test/tracker.png",
]:
 assert blocked(url),url
 assert not blocked(url,"document"),url
for url in [
 "https://github.com/images/logo.png",
 "https://github.com.evil.example/notifications/beacon/x.gif",
 "https://app.ashbyhq.com/logo.png",
 "https://email.unsplash.com/image.jpg",
 "http://127.0.0.1:18764/pxlquiet-test/normal.png",
 "https://example.com/logo.png?redirect=https://github.com/notifications/beacon/x.gif"
]:
 assert not blocked(url),url
for index,row in enumerate(json.loads((root/"Sources/catalog.json").read_text())):
 rule=rules[row["ruleIndex"]]
 assert re.search(rule["trigger"]["url-filter"],row["syntheticURL"],re.I), row
print(f"PASS: {18+len(json.loads((root/'Sources/catalog.json').read_text()))} expanded URL checks, {len(rules)} total rules")
