
import Foundation
enum InspectionStatus: String, Codable {case analyzed, noHTML, protected, unsupported, tooLarge}
struct MessageInspection: Codable {
    let status: InspectionStatus
    let report: DetectorReport?
}
struct MessageInspector {
    let detector: HTMLDetector
    static let maxBytes=8_000_000
    private enum Failure:Error {case malformed, protected, tooLarge}
    func inspect(_ original:Data)->MessageInspection {
        guard original.count<=Self.maxBytes else {return .init(status:.tooLarge,report:nil)}
        guard let transport=String(data:original,encoding:.isoLatin1) else {return .init(status:.unsupported,report:nil)}
        let text=transport.replacingOccurrences(of:"\r\n",with:"\n").replacingOccurrences(of:"\r",with:"\n")
        do {
            var count=0
            let html=try parse(text,depth:0,count:&count)
            if html.isEmpty {return .init(status:.noHTML,report:nil)}
            guard html.count==1 else {return .init(status:.unsupported,report:nil)}
            return .init(status:.analyzed,report:detector.analyze(html[0]))
        } catch Failure.protected {return .init(status:.protected,report:nil)}
          catch Failure.tooLarge {return .init(status:.tooLarge,report:nil)}
          catch {return .init(status:.unsupported,report:nil)}
    }

    private func parse(_ text:String,depth:Int,count:inout Int) throws->[String] {
        count+=1
        guard count<=128,depth<=12,let split=text.range(of:"\n\n") else {throw Failure.malformed}
        let header=String(text[..<split.lowerBound])
        guard header.utf8.count<=128_000 else {throw Failure.malformed}
        let body=String(text[split.upperBound...])
        var fields:[String:String]=[:], last:String?
        let relevant=Set(["content-type","content-transfer-encoding","content-disposition"])
        for line in header.split(separator:"\n",omittingEmptySubsequences:false) {
            if line.hasPrefix(" ") || line.hasPrefix("\t") {
                guard let last else {throw Failure.malformed}
                if relevant.contains(last) {fields[last,default:""]+=" "+line.trimmingCharacters(in:.whitespaces)}
                continue
            }
            guard let sep=line.firstIndex(of:":") else {throw Failure.malformed}
            let key=line[..<sep].lowercased()
            guard !key.isEmpty,key.utf8.allSatisfy({ (33...126).contains($0) && $0 != 58 }) else {throw Failure.malformed}
            last=key
            if !relevant.contains(key) {continue}
            guard fields[key]==nil else {throw Failure.malformed}
            fields[key]=line[line.index(after:sep)...].trimmingCharacters(in:.whitespaces)
        }
        let contentType=fields["content-type"] ?? "text/plain"
        let type=contentType.split(separator:";",maxSplits:1).first?.trimmingCharacters(in:.whitespaces).lowercased() ?? ""
        guard !type.isEmpty else {throw Failure.malformed}
        if ["multipart/signed","multipart/encrypted","application/pkcs7-mime","application/x-pkcs7-mime",
            "application/pkcs7-signature","application/x-pkcs7-signature","application/pgp-encrypted","application/pgp-signature"].contains(type) {
            throw Failure.protected
        }
        let disposition=fields["content-disposition"] ?? ""
        if disposition.split(separator:";",maxSplits:1).first?.trimmingCharacters(in:.whitespaces).lowercased()=="attachment" ||
            hasFilename(disposition) || hasFilename(contentType) || type=="message/rfc822" {return []}
        let encoding=(fields["content-transfer-encoding"] ?? "7bit").lowercased()
        if type.hasPrefix("multipart/") {
            guard ["multipart/mixed","multipart/alternative","multipart/related"].contains(type),
                  ["7bit","8bit","binary"].contains(encoding),
                  let boundary=try param(contentType,"boundary"),!boundary.isEmpty,boundary.utf8.count<=70,
                  boundary.utf8.allSatisfy({(32...126).contains($0)}) else {throw Failure.malformed}
            let parts=try splitParts(body,boundary:boundary)
            var found:[String]=[]
            for part in parts {found+=try parse(part,depth:depth+1,count:&count)}
            return found
        }
        guard type=="text/html" else {return []}
        let decoded:Data
        switch encoding {
        case "7bit","8bit","binary":
            guard let bytes=body.data(using:.isoLatin1) else {throw Failure.malformed};decoded=bytes
        case "base64":
            let cleaned=body.unicodeScalars.filter{!CharacterSet.whitespacesAndNewlines.contains($0)}
            guard let bytes=Data(base64Encoded:String(String.UnicodeScalarView(cleaned))) else {throw Failure.malformed};decoded=bytes
        case "quoted-printable":
            guard let bytes=body.data(using:.isoLatin1),let out=decodeQP(bytes) else {throw Failure.malformed};decoded=out
        default:throw Failure.malformed
        }
        guard decoded.count<=2_000_000 else {throw Failure.tooLarge}
        let charset=(try param(contentType,"charset") ?? "utf-8").lowercased()
        let charEncoding:String.Encoding
        switch charset {
        case "utf-8","utf8":charEncoding = .utf8
        case "us-ascii","ascii":charEncoding = .ascii
        case "iso-8859-1","latin1":charEncoding = .isoLatin1
        case "windows-1252","cp1252":charEncoding = .windowsCP1252
        default:throw Failure.malformed
        }
        guard let html=String(data:decoded,encoding:charEncoding) else {throw Failure.malformed}
        return [html]
    }

    private func param(_ text:String,_ key:String) throws -> String? {
        let prefix="(?i)(?:^|;)\\s*"+NSRegularExpression.escapedPattern(for:key)+#"\s*="#
        let pattern=prefix+#"\s*(?:"([^"]*)"|([^";\s]+))(?=\s*(?:;|$))"#
        let regex=try NSRegularExpression(pattern:pattern)
        let range=NSRange(text.startIndex...,in:text)
        let matches=regex.matches(in:text,range:range)
        let markers=try NSRegularExpression(pattern:prefix).numberOfMatches(in:text,range:range)
        guard matches.count==markers,matches.count<=1 else {throw Failure.malformed}
        guard let match=matches.first else {return nil}
        for n in 1...2 {if let r=Range(match.range(at:n),in:text) {return String(text[r])}}
        throw Failure.malformed
    }
    private func hasFilename(_ text:String)->Bool {
        text.range(of:#"(?i)(?:^|;)\s*(filename|name)(?:\*\d*\*?)?\s*="#,options:.regularExpression) != nil
    }
    private func splitParts(_ body:String,boundary:String)throws->[String] {
        let lines=body.split(separator:"\n",omittingEmptySubsequences:false)
        let opening="--"+boundary,closing=opening+"--"
        var parts:[String]=[],start:Int?,closed=false
        for (i,line) in lines.enumerated() {
            let val=line.trimmingCharacters(in:.whitespaces)
            guard val==opening || val==closing else {continue}
            if let begin=start {
                guard i>=begin,parts.count<128 else {throw Failure.malformed}
                parts.append(lines[begin..<i].joined(separator:"\n"))
            }
            if val==closing {closed=true;break}
            start=i+1
        }
        guard closed,!parts.isEmpty else {throw Failure.malformed}
        return parts
    }
    private func decodeQP(_ data:Data)->Data? {
        let b=Array(data);var output=[UInt8]();output.reserveCapacity(b.count);var i=0
        func hex(_ b:UInt8)->UInt8? {
            switch b {case 48...57:return b-48;case 65...70:return b-55;case 97...102:return b-87;default:return nil}
        }
        while i<b.count {
            if b[i] != 61 {output.append(b[i]);i+=1;continue}
            if i+1<b.count,b[i+1]==10 {i+=2;continue}
            guard i+2<b.count,let high=hex(b[i+1]),let low=hex(b[i+2]) else {return nil}
            output.append(high*16+low);i+=3
        }
        return Data(output)
    }
}
