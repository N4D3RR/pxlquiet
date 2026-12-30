
import Foundation
@main struct MIMEInspectorTests {
 static func main() throws {
    let d=HTMLDetector(rules:[DetectorRule(vendor:"Known",expression:#"^https://known\.example/track/"#)])
    let i=MessageInspector(detector:d)
    let html = #"<img src="https://known.example/track/1"><img src="https://unknown.example/x" width="1" height="1">"#
    func msg(_ type:String,_ body:String,_ encoding:String="7bit",_ extras:String="")->Data {
        Data(("MIME-Version: 1.0\r\nContent-Type: "+type+"\r\nContent-Transfer-Encoding: "+encoding+"\r\n"+extras+"\r\n"+body).utf8)
    }
    let quoted = html.replacingOccurrences(of:"=",with:"=3D")
    let alternatives="--b\r\nContent-Type: text/plain\r\n\r\nPlain body\r\n--b\r\nContent-Type: text/html; charset=utf-8\r\n\r\n"+html+"\r\n--b--\r\n"
    let signed = "--s\r\nContent-Type: text/html\r\n\r\n"+html+"\r\n--s\r\nContent-Type: application/pkcs7-signature\r\n\r\nsigned\r\n--s--\r\n"
    let mixed = "--m\r\nContent-Type: multipart/alternative; boundary=b\r\n\r\n"+alternatives+"--m\r\nContent-Type: text/html\r\nContent-Disposition: attachment; filename=\"attachment.html\"\r\n\r\n"+html+"\r\n--m--\r\n"
    let nestedSigned = "--m\r\nContent-Type: text/html\r\n\r\n"+html+"\r\n--m\r\nContent-Type: multipart/signed; boundary=s\r\n\r\n"+signed+"--m--\r\n"
    let duplicate = "--b\r\nContent-Type: text/html\r\n\r\n"+html+"\r\n--b\r\nContent-Type: text/html\r\n\r\n"+html+"\r\n--b--\r\n"
    let cases: [(Data,InspectionStatus,Int,Int)] = [
      (msg("text/html; charset=utf-8",html),.analyzed,1,1),
      (msg("text/html",Data(html.utf8).base64EncodedString(),"base64"),.analyzed,1,1),
      (msg("text/html; charset=utf-8",quoted,"quoted-printable"),.analyzed,1,1),
      (msg("text/html; charset=utf-8",quoted.replacingOccurrences(of:"known.example",with:"known.=\r\nexample"),"quoted-printable"),.analyzed,1,1),
      (msg("multipart/alternative; boundary=\"b\"",alternatives),.analyzed,1,1),
      (msg("multipart/alternative; boundary = \"b\"",alternatives),.analyzed,1,1),
      (msg("multipart/alternative; boundary=b; boundary=c",alternatives),.unsupported,0,0),
      (msg("text/html; charset = utf-8",html+"<p>Caffè</p>","8bit"),.analyzed,1,1),
      (msg("text/html; charset=utf-8; charset=unknown",html),.unsupported,0,0),
      (msg("multipart/mixed; boundary=m",mixed),.analyzed,1,1),
      (msg("multipart/signed; boundary=s",signed),.protected,0,0),
      (msg("multipart/encrypted; boundary=s",signed),.protected,0,0),
      (msg("multipart/mixed; boundary=m",nestedSigned),.protected,0,0),
      (msg("application/pkcs7-mime; smime-type=enveloped-data","encrypted"),.protected,0,0),
      (msg("text/plain",html),.noHTML,0,0),
      (msg("text/html",html,"7bit","Content-Disposition: attachment; filename=x.html\r\n"),.noHTML,0,0),
      (msg("text/html; name=x.html",html),.noHTML,0,0),
      (msg("multipart/alternative; boundary=b",duplicate),.unsupported,0,0),
      (msg("multipart/mixed; boundary=b",alternatives.replacingOccurrences(of:"--b--",with:"missing")), .unsupported,0,0),
      (msg("text/html",html,"rot13"),.unsupported,0,0),
      (msg("text/html","invalid!base64","base64"),.unsupported,0,0),
      (msg("text/html; charset=not-a-real-charset",html),.unsupported,0,0),
      (msg("text/html",html,"7bit","Content-Type: text/plain\r\n"),.unsupported,0,0),
      (Data(repeating:65,count:8_000_001),.tooLarge,0,0),
      (Data("Content-Type: text/html\r\nmissing separator".utf8),.unsupported,0,0),
      (msg("text/html",html,"7bit","X-Long: "+String(repeating:"x",count:140_000)+"\r\n"),.unsupported,0,0),
      (msg("text/html; charset=unknown",html),.unsupported,0,0)
    ]
    for (n,c) in cases.enumerated() {
      let result=i.inspect(c.0)
      guard result.status==c.1, result.report?.known ?? 0 == c.2, result.report?.suspected ?? 0 == c.3 else {
        fatalError("MIME case \(n+1): \(result.status) expected \(c.1), \(String(describing:result.report))")
      }
    }
    print("PASS: \(cases.count) synthetic MIME and protected-message safety cases")
 }
}
