import Foundation
import WebKit

let path = CommandLine.arguments[1]
let json = try String(contentsOfFile: path, encoding: .utf8)
let root = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
let store = WKContentRuleListStore(url: root)!
store.compileContentRuleList(forIdentifier: "PxlQuietPrototype", encodedContentRuleList: json) { list, error in
    if let error { print("FAIL WebKit: \(error)"); exit(1) }
    guard list != nil else { print("FAIL missing compiled list"); exit(2) }
    print("PASS: WebKit compiled content-rule list")
    exit(0)
}
DispatchQueue.main.asyncAfter(deadline: .now()+30) { print("FAIL WebKit timed out"); exit(3) }
RunLoop.main.run()
