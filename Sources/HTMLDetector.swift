
import Foundation
import libxml2

struct DetectorRule {
    let vendor: String
    let expression: String
}
struct DetectorReport: Equatable, Codable {
    var known = 0
    var suspected = 0
    var vendors: [String: Int] = [:]
    var truncated = false
    enum CodingKeys: String, CodingKey {
        case known = "catalogMatches"
        case suspected = "suspectedPixels"
        case vendors = "matchedVendorLabels"
        case truncated = "incomplete"
    }
}

struct HTMLDetector {
    private let rules: [(String, NSRegularExpression)]
    private static let maxBytes = 2_000_000
    private static let maxNodes = 50_000
    private static let maxImages = 2_000

    init(rules: [DetectorRule]) {
        self.rules = rules.compactMap { rule in
            guard let regex = try? NSRegularExpression(pattern: rule.expression, options: [.caseInsensitive]) else {return nil}
            return (rule.vendor, regex)
        }
    }

    /// Analyze HTML without rendering, changing it or fetching resources. Return counts only.
    /// The caller must pass decoded HTML, not MIME or a full message. Bounded input; no external entities.
    func analyze(_ html: String) -> DetectorReport {
        guard html.utf8.count <= Self.maxBytes else { return DetectorReport(truncated:true) }
        let bytes = Array(html.utf8CString)
        let flags = Int32(HTML_PARSE_NONET.rawValue | HTML_PARSE_NOERROR.rawValue |
                          HTML_PARSE_NOWARNING.rawValue | HTML_PARSE_NODEFDTD.rawValue)
        let document = bytes.withUnsafeBufferPointer {
            htmlReadMemory($0.baseAddress, Int32($0.count-1), nil, "UTF-8", flags)
        }
        guard let document else {return DetectorReport(truncated: !html.isEmpty)}
        defer {xmlFreeDoc(document)}
        var stack: [xmlNodePtr] = []
        if let root = xmlDocGetRootElement(document) { stack.append(root) }
        var seen = Set<String>()
        var report = DetectorReport()
        var nodeCount = 0
        var imageCount = 0
        while let node = stack.popLast() {
            nodeCount += 1
            if nodeCount > Self.maxNodes {report.truncated = true; break}
            if let next=node.pointee.next {stack.append(next)}
            guard node.pointee.type == XML_ELEMENT_NODE,
                  let namePointer = node.pointee.name else {continue}
            let name = String(cString:namePointer).lowercased()
            if ["script","style","template","noscript"].contains(name) {continue}
            if let children=node.pointee.children {stack.append(children)}
            guard name=="img" else {continue}
            imageCount += 1
            if imageCount > Self.maxImages {report.truncated = true; break}
            guard var raw = attr(node,"src")?.trimmingCharacters(in:.whitespacesAndNewlines),
                  raw.utf8.count <= 8192 else {continue}
            if raw.hasPrefix("//") {raw="https:"+raw}
            guard let url = URLComponents(string:raw),
                  let scheme=url.scheme?.lowercased(), ["https","http"].contains(scheme),
                  let host = url.host, !host.isEmpty, url.user == nil, url.password == nil else {continue}
            if seen.contains(raw) {continue}
            let range = NSRange(raw.startIndex...,in:raw)
            if let (vendor,_) = rules.first(where: {$0.1.firstMatch(in:raw,range:range) != nil}) {
                seen.insert(raw)
                report.known += 1
                report.vendors[vendor,default:0] += 1
                continue
            }
            // Conservative heuristic: two explicitly tiny dimensions, not a single dimension.
            if url.path.lowercased().contains("spacer") || url.path.lowercased().hasSuffix("/transparent.gif") {continue}
            let css=inlineDimensions(attr(node,"style") ?? "")
            if isTiny(css["width"] ?? attr(node,"width")), isTiny(css["height"] ?? attr(node,"height")) {
                seen.insert(raw)
                report.suspected += 1
            }
        }
        return report
    }

    private func attr(_ node: xmlNodePtr, _ key: String) -> String? {
        let value=key.withCString { ptr in
            ptr.withMemoryRebound(to:xmlChar.self,capacity:key.utf8.count+1) {xmlGetProp(node,$0)}
        }
        guard let value else {return nil}
        defer {xmlFree(value)}
        return String(cString:value)
    }

    private func inlineDimensions(_ style:String)->[String:String] {
        var values:[String:String]=[:]
        var important=Set<String>()
        for decl in style.split(separator:";") {
            let pair=decl.split(separator:":",maxSplits:1)
            guard pair.count==2 else {continue}
            let name=pair[0].trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
            guard name=="width" || name=="height" else {continue}
            let value=pair[1].trimmingCharacters(in:.whitespacesAndNewlines).lowercased()
            let priority=value.hasSuffix("!important")
            if important.contains(name) && !priority {continue}
            if priority {important.insert(name)}
            values[name]=value
        }
        return values
    }
    private func isTiny(_ value: String?) -> Bool {
        guard var value=value?.lowercased().trimmingCharacters(in:.whitespacesAndNewlines) else {return false}
        if value.hasSuffix("!important") {value=String(value.dropLast(10)).trimmingCharacters(in:.whitespacesAndNewlines)}
        if value.hasSuffix("px") {value=String(value.dropLast(2)).trimmingCharacters(in:.whitespacesAndNewlines)}
        guard let number=Double(value),number.isFinite else {return false}
        return number == 0 || number == 1
    }
}
