
import pathlib,re,json
root=pathlib.Path(__file__).parent.parent
data=json.loads((root/"Sources/vendor-patterns.json").read_text())
starter=json.loads((root/"Sources/rules-v0.1.json").read_text())
rules=list(starter)
catalog=[]
quarantined=[]
# Conservative URL-only scope: do not infer a tracking endpoint from an entire
# host, a generic redirect path, an image library, or a broad application API.
# Retain the original catalog for future evidence-based review; quarantine does
# not mean the vendor has no trackers. The retained paths are still hypotheses.
ambiguous_paths={"/i/", "/r/", "/c/", "/j/", "/a/", "/l/", "/e/", "/rd/", "/api", "/imp", "/case", "/site", "/g", "/icp", "/imagelibrary/", "/footer-image", "/image/", "/offer/", "/clicks/", "/logging/ping", "/api/science/", "/mailer/index.php/campaigns/", "/index.php/campaigns/", "/api/invite/outbound/"}

def esc(s):
 return re.sub(r'([\\.^$*+?{}\[\]()|])',r'\\\1',s)
seen={r["trigger"]["url-filter"] for r in rules}
for row in data:
 vendor,host,path=row
 reason=None
 if host.count(".")==1 and host.split(".")[-1] in {"hubspotemail","hubspotfree","signaux","senal","signale","sidekickopen","sigopn","hsmsdd"}:
  reason="incomplete hostname; cannot infer TLD"
 elif not path or path=="/":
  reason="whole-host rule without independently verified exclusive tracking scope"
 elif path.lower() in ambiguous_paths:
  reason="generic path; legitimate image or redirect could share prefix"
 if reason:
  quarantined.append({"vendor":vendor,"host":host,"path":path,"reason":reason})
  continue
 regex=r"^https?://([a-z0-9-]+\.)*"+esc(host)
 if not path or path=="/":
  regex+="/"
 else:
  regex+=esc(path)
  if "?" not in path and not path.endswith("/"):
   regex+=r"([/?].*)?$"
 if regex in seen:continue
 seen.add(regex)
 idx=len(rules)
 rules.append({"trigger":{"url-filter":regex,"resource-type":["image"]},"action":{"type":"block"}})
 synthetic="https://"+host+(path or "/")
 if path.endswith("/") or "?" in path:
  synthetic+="synthetic"
 catalog.append({"vendor":vendor,"host":host,"path":path,"ruleIndex":idx,"syntheticURL":synthetic})
rules.append({"trigger":{"url-filter":r"^http://127\.0\.0\.1:18764/pxlquiet-test/tracker\.png([?].*)?$","resource-type":["image"]},"action":{"type":"block"}})
(root/"Sources/rules.json").write_text(json.dumps(rules,indent=2)+"\n")
(root/"Sources/catalog.json").write_text(json.dumps(catalog,indent=2,ensure_ascii=False)+"\n")
(root/"Sources/quarantined-patterns.json").write_text(json.dumps(quarantined,indent=2,ensure_ascii=False)+"\n")
print("Active",len(rules),"rules; adapted",len(catalog),"patterns from",len(set(r['vendor'] for r in catalog)),"vendor labels; quarantined",len(quarantined))
