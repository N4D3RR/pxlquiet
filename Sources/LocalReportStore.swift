
import Foundation
import CryptoKit

enum RecordResult: Equatable {case recorded, duplicate, incomplete}
enum ReportStoreError: Error {case invalidReport, invalidStore, limitReached}

struct ReportSummary: Equatable {
    var inspected=0
    var catalogMatches=0
    var suspectedPixels=0
    var vendorLabels:[String:Int]=[:]
}

/// Host-only local storage. No message bodies, URLs, paths, subjects or sender identities.
/// Deduplication hashes are keyed, local pseudonyms for exact input bytes, not global identifiers.
struct LocalReportStore {
    let fileURL:URL
    private let maxRecords=10_000
    private let maxFileBytes=4_000_000
    private struct Bucket:Codable,Equatable {
        let day:Int
        var fingerprints:[String]=[]
        var catalogMatches=0
        var suspectedPixels=0
        var vendorLabels:[String:Int]=[:]
    }
    private struct State:Codable,Equatable {
        var version=1
        let key:Data
        var days:[Bucket]=[]
    }
    static func standard() -> LocalReportStore? {
        guard let directory=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask).first else {return nil}
        return .init(fileURL:directory.appendingPathComponent("PxlQuiet/Report/summary.json"))
    }
    func record(data:Data,report:DetectorReport,now:Date=Date()) throws -> RecordResult {
        if report.truncated {return .incomplete}
        guard !data.isEmpty,data.count<=8_000_000,validCounts(report) else {throw ReportStoreError.invalidReport}
        let day=utcDay(now)
        var state=try load() ?? State(key:SymmetricKey(size:.bits256).withUnsafeBytes{Data($0)})
        let changed=prune(&state,today:day)
        let digest=Data(HMAC<SHA256>.authenticationCode(for:data,using:SymmetricKey(data:state.key))).base64EncodedString()
        if state.days.contains(where:{$0.fingerprints.contains(digest)}) {
            if changed {try save(state)}
            return .duplicate
        }
        guard state.days.reduce(0,{$0+$1.fingerprints.count})<maxRecords else {throw ReportStoreError.limitReached}
        if let n=state.days.firstIndex(where:{$0.day==day}) {
            state.days[n].fingerprints.append(digest)
            state.days[n].catalogMatches+=report.known
            state.days[n].suspectedPixels+=report.suspected
            for (label,count) in report.vendors {state.days[n].vendorLabels[label,default:0]+=count}
        } else {
            var b=Bucket(day:day)
            b.fingerprints=[digest];b.catalogMatches=report.known;b.suspectedPixels=report.suspected;b.vendorLabels=report.vendors
            state.days.append(b)
        }
        try save(state)
        return .recorded
    }
    func summary(now:Date=Date())throws->ReportSummary {
        guard var state=try load() else {return .init()}
        if prune(&state,today:utcDay(now)) {try save(state)}
        var result=ReportSummary()
        for b in state.days {
            result.inspected+=b.fingerprints.count
            result.catalogMatches+=b.catalogMatches
            result.suspectedPixels+=b.suspectedPixels
            for (label,count) in b.vendorLabels {result.vendorLabels[label,default:0]+=count}
        }
        return result
    }
    func clear() throws {
        if FileManager.default.fileExists(atPath:fileURL.path) {try FileManager.default.removeItem(at:fileURL)}
    }
    private func utcDay(_ date:Date)->Int {Int(floor(date.timeIntervalSince1970/86400))}
    @discardableResult private func prune(_ state:inout State,today:Int)->Bool {
        let before=state.days.count
        state.days.removeAll {$0.day<today-29 || $0.day>today}
        return before != state.days.count
    }
    private func validCounts(_ r:DetectorReport)->Bool {
        guard (0...2000).contains(r.known),(0...2000).contains(r.suspected),r.known+r.suspected<=2000,r.vendors.count<=400 else {return false}
        guard r.vendors.allSatisfy({!$0.key.isEmpty && $0.key.utf8.count<=200 && (1...2000).contains($0.value)}) else {return false}
        return r.vendors.values.reduce(0,+)==r.known
    }
    private func load() throws -> State? {
        guard FileManager.default.fileExists(atPath:fileURL.path) else {return nil}
        let values=try fileURL.resourceValues(forKeys:[.isRegularFileKey,.fileSizeKey])
        guard values.isRegularFile==true,let size=values.fileSize,size<=maxFileBytes else {throw ReportStoreError.invalidStore}
        let state=try JSONDecoder().decode(State.self,from:Data(contentsOf:fileURL))
        try validate(state)
        return state
    }
    private func validate(_ s:State)throws {
        guard s.version==1,s.key.count==32,s.days.count<=30 else {throw ReportStoreError.invalidStore}
        var seen=Set<String>(),days=Set<Int>(),records=0
        for b in s.days {
            guard days.insert(b.day).inserted,!b.fingerprints.isEmpty,b.fingerprints.count<=maxRecords else {throw ReportStoreError.invalidStore}
            records+=b.fingerprints.count
            guard records<=maxRecords else {throw ReportStoreError.invalidStore}
            let cap=b.fingerprints.count*2000
            guard (0...cap).contains(b.catalogMatches),(0...cap).contains(b.suspectedPixels),b.catalogMatches+b.suspectedPixels<=cap,
                  b.vendorLabels.count<=400,b.vendorLabels.allSatisfy({!$0.key.isEmpty && $0.key.utf8.count<=200 && (1...cap).contains($0.value)}),
                  b.vendorLabels.values.reduce(0,+)==b.catalogMatches else {throw ReportStoreError.invalidStore}
            for h in b.fingerprints {guard h.count==44,Data(base64Encoded:h)?.count==32,seen.insert(h).inserted else {throw ReportStoreError.invalidStore}}
        }
    }
    private func save(_ s:State)throws {
        try validate(s)
        let folder=fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        let data=try JSONEncoder().encode(s)
        guard data.count<=maxFileBytes else {throw ReportStoreError.limitReached}
        try data.write(to:fileURL,options:.atomic)
        try FileManager.default.setAttributes([.posixPermissions:0o600],ofItemAtPath:fileURL.path)
    }
}
