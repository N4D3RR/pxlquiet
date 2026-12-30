
import Foundation
@main struct DetectorTests {
 static func main() throws {
    let rules = [
        DetectorRule(vendor: "Example Known", expression: #"^https://known\.example/track/"#)
    ]
    let detector = HTMLDetector(rules: rules)
    let cases: [(String,Int,Int)] = [
        (#"<img src="https://known.example/track/1" width="100" height="100">"#,1,0),
        (#"<img SRC='https://unlisted.example/open?x=1' HEIGHT='1' WIDTH='1'>"#,0,1),
        (#"<img src="https://unlisted.example/p" style="height: 1px; width: 1px;">"#,0,1),
        (#"<img src="https://unlisted.example/p" width=0 height=1>"#,0,1),
        (#"<img src="https://unlisted.example/logo.png" height=20 width=1>"#,0,0),
        (#"<img src="https://unlisted.example/spacer.gif" width=1 height=1>"#,0,0),
        (#"<img src="cid:test" height=1 width=1><img src="data:image/gif;base64,abc" width=1 height=1>"#,0,0),
        (#"<a href="https://known.example/track/1">link</a>"#,0,0),
        (#"<!-- <img src='https://unlisted.example/p' width=1 height=1> -->"#,0,0),
        (#"<img src="https://unknown.example/img" width=100 height=100>"#,0,0),
        (#"<img src="https://known.example/track/1"><img src="https://known.example/track/1">"#,1,0),
        (#"<img alt="1 > 0" src="https://unlisted.example/p?a=1&amp;b=2" width=1 height=1>"#,0,1),
        (#"<script>var x='<img src=https://unlisted.example/p width=1 height=1>';</script>"#,0,0),
        (#"<img src="https://unknown.example/tracking.png" width=1 height=100 style="width: 100px;">"#,0,0),
        (#"<img src="https://known.example.evil.example/track/1" width=80 height=80>"#,0,0)
    ]
    for (i,c) in cases.enumerated() {
        let r = detector.analyze(c.0)
        if r.known != c.1 || r.suspected != c.2 {
            print("FAIL case \(i+1): \(r.known)/\(r.suspected) expected \(c.1)/\(c.2)")
            exit(1)
        }
    }
    let report = detector.analyze(cases[0].0)
    assert(report.vendors["Example Known"] == 1)
    assert(detector.analyze(String(repeating:"a",count:2_100_000)).truncated)
    print("PASS: \(cases.count + 2) detector tests, no network or mail access")
 }
}
