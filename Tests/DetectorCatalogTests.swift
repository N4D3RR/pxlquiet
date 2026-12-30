
import Foundation
@main struct DetectorCatalogTests {
  static func main() throws {
    let rulesData=try Data(contentsOf:URL(fileURLWithPath:"Sources/rules.json"))
    let catData=try Data(contentsOf:URL(fileURLWithPath:"Sources/catalog.json"))
    let rules=try DetectorCatalog.load(rules:rulesData,catalog:catData)
    guard rules.count==232 else {fatalError("Expected 232 production image rules excluding localhost diagnostic")}
    let d=HTMLDetector(rules:rules)
    let cases: [(String,Int,Int)] = [
      (#"<img src='https://github.com/notifications/beacon/x.gif'>"#,1,0),
      (#"<img src='//app.ashbyhq.com/api/beacon/email-read/abc'>"#,1,0),
      (#"<img src='https://github.com.evil.example/notifications/beacon/x.gif'>"#,0,0),
      (#"<img src='https://github.com@evil.example/notifications/beacon/x.gif'>"#,0,0),
      (#"<img src='https://github.com/images/logo.png' width=300 height=80>"#,0,0),
      (#"<img src='https://track.mixmax.com/assets/logo.png' width=300 height=80>"#,0,0),
      (#"<img src='https://web.frontapp.com/api/images/avatar.png' width=300 height=80>"#,0,0),
      (#"<img src='https://neutral.example/a' width=50 height=50><img src='https://neutral.example/a' width=1 height=1>"#,0,1),
      (#"<img src='https://neutral.example/a' width=1 height=1 style='width:80px!important;width:1px'>"#,0,0),
      (#"<img src='https://neutral.example/a' width=1 height=1 style='width: 1%;'>"#,0,0),
      (#"<img src='https://neutral.example/a' height=1>"#,0,0),
      (#"<template><img src='https://neutral.example/a' width=1 height=1></template>"#,0,0),
      (#"<img src='http://127.0.0.1:18764/pxlquiet-test/tracker.png'>"#,0,0),
      (#"<img src='https://github.com/notifications/beacon/x.gif'><img src='https://github.com/notifications/beacon/x.gif'>"#,1,0)
    ]
    for (i,c) in cases.enumerated() {
      let r=d.analyze(c.0)
      guard r.known==c.1 && r.suspected==c.2 else {fatalError("Catalog case \(i+1): \(r)")}
    }
    let report=d.analyze(cases[0].0)
    guard report.vendors["GitHub"]==1 else {fatalError("Vendor attribution failed")}
    let huge=String(repeating:"<p>Text</p>",count:200_000)
    guard d.analyze(huge).truncated else {fatalError("Input bound failed")}
    let images=(0..<500).map{"<img src='https://neutral.example/image-\($0)' width=80 height=60>"}.joined()
    let start=Date()
    guard d.analyze(images).known==0 && d.analyze(images).suspected==0 else {fatalError("False positives")}
    print("Elapsed for two 500-image scans: \(String(format:"%.3f",Date().timeIntervalSince(start)))s")
    let overflow=(0..<2100).map{"<img src='https://neutral.example/test-\($0)'>"}.joined()
    guard d.analyze(overflow).truncated else {fatalError("Image-count safety bound failed")}
    print("PASS: \(cases.count+5) catalog and safety checks")
  }
}
