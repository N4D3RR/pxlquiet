
import http.server, pathlib, time, zlib, struct, random, json, ssl
from email.message import EmailMessage
from email import policy
root=pathlib.Path(__file__).parent
nonce=hex(random.getrandbits(64))[2:]
port=18764
log=root/"live-test-result.json"
def png(color):
 def chunk(tag,data):
  payload=tag+data
  return struct.pack(">I",len(data))+payload+struct.pack(">I",zlib.crc32(payload)&0xffffffff)
 return b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">2I5B",2,2,8,2,0,0,0))+chunk(b"IDAT",zlib.compress((b"\0"+bytes(color)*2)*2))+chunk(b"IEND",b"")
counts={"normal":0,"tracker":0}
class Handler(http.server.BaseHTTPRequestHandler):
 def do_GET(self):
  p=self.path.split("?",1)
  if len(p)!=2 or p[1]!=nonce:
   self.send_error(404);return
  route={"/pxlquiet-test/normal.png":"normal","/pxlquiet-test/tracker.png":"tracker"}.get(p[0])
  if route is None:
   self.send_error(404);return
  counts[route]+=1
  log.write_text(json.dumps(counts)+"\n")
  data=png((0,160,50) if route=="normal" else (210,50,20))
  self.send_response(200)
  self.send_header("Content-Type","image/png")
  self.send_header("Content-Length",str(len(data)))
  self.send_header("Cache-Control","no-store")
  self.end_headers();self.wfile.write(data)
 def log_message(self,*_): pass
with http.server.HTTPServer(("127.0.0.1",port),Handler) as server:
 server.timeout=1
 message=EmailMessage(policy=policy.SMTP)
 message["From"]="PxlQuiet Test <test@example.invalid>"
 message["To"]="Local test <local@example.invalid>"
 message["Subject"]="PxlQuiet: test sintetico locale"
 message["Message-ID"]=f"<pxlquiet-{nonce}@example.invalid>"
 message.set_content("Test locale sintetico, nessuna email inviata.")
 message.add_alternative(f"""<!DOCTYPE html><html><body><h2>PxlQuiet - Test locale</h2><p>Immagine verde normale: deve essere visibile.</p><img width="80" height="80" alt="Controllo" src="http://127.0.0.1:{port}/pxlquiet-test/normal.png?{nonce}"><p>Pixel sintetico: deve essere bloccato.</p><img width="1" height="1" alt="" src="http://127.0.0.1:{port}/pxlquiet-test/tracker.png?{nonce}"></body></html>""",subtype="html")
 (root/"PxlQuiet-Test.eml").write_bytes(message.as_bytes())
 log.write_text(json.dumps(counts)+"\n")
 print("READY:",root/"PxlQuiet-Test.eml",flush=True)
 until=time.monotonic()+240
 while time.monotonic()<until:
  server.handle_request()
  if counts["tracker"]:break
  if counts["normal"]:
   # Keep listening briefly in case the blocked request is late.
   if not locals().get("normal_at"):normal_at=time.monotonic()
   if time.monotonic()-normal_at>12:break
 print("RESULT:",counts,flush=True)
 if counts["normal"] and not counts["tracker"]: print("PASS: normal image loaded; test tracker not requested.",flush=True)
 elif counts["tracker"]: print("FAIL: tracker requested.",flush=True)
 else: print("INCONCLUSIVE: no normal image request.",flush=True)
