
import Foundation
@main struct ReportTests {
 static func main() throws {
    let dir=FileManager.default.temporaryDirectory.appendingPathComponent("pxlquiet-report-test-"+UUID().uuidString,isDirectory:true)
    try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:false)
    defer {try? FileManager.default.removeItem(at:dir)}
    let url=dir.appendingPathComponent("stats.json")
    let store=LocalReportStore(fileURL:url)
    let base=Date(timeIntervalSince1970:1_800_000_000)
    func day(_ n:Int)->Date{ base.addingTimeInterval(Double(n)*86400) }
    let raw1=Data("PRIVATE SYNTHETIC MESSAGE BODY x@y.invalid".utf8)
    let raw2=Data("OTHER SYNTHETIC MESSAGE".utf8)
    let r1=DetectorReport(known:2,suspected:1,vendors:["GitHub":2])
    let r2=DetectorReport(known:1,suspected:0,vendors:["Ashby":1])
    func require(_ value:Bool,_ message:String) {if !value {fatalError(message)}}
    let empty=try store.summary(now:day(0))
    require(empty.inspected==0 && !FileManager.default.fileExists(atPath:url.path),"empty store must not be created")
    require(try store.record(data:raw1,report:r1,now:day(0)) == .recorded,"first record")
    require(try store.record(data:raw1,report:r1,now:day(1)) == .duplicate,"dedup across days")
    require(try store.record(data:raw2,report:r2,now:day(1)) == .recorded,"second record")
    let summary=try LocalReportStore(fileURL:url).summary(now:day(1))
    require(summary.inspected==2 && summary.catalogMatches==3 && summary.suspectedPixels==1 && summary.vendorLabels["GitHub"]==2,"persisted summary")
    let json=try String(contentsOf:url,encoding:.utf8)
    require(!json.contains("PRIVATE SYNTHETIC") && !json.contains("x@y.invalid") && !json.contains("OTHER SYNTHETIC"),"no body/sender saved")
    require(try store.record(data:Data("truncated".utf8),report:DetectorReport(known:0,suspected:0,vendors:[:],truncated:true),now:day(1)) == .incomplete,"incomplete report rejected")
    let retained=try store.summary(now:day(29))
    require(retained.inspected==2,"day 29 included")
    let expired=try store.summary(now:day(30))
    require(expired.inspected==1 && expired.catalogMatches==1 && expired.vendorLabels["GitHub"]==nil,"day 0 expired")
    require(try store.record(data:raw1,report:r1,now:day(30)) == .recorded,"expired digest allowed again")
    require(try store.summary(now:day(30)).inspected==2,"dedup expiry")
    let zero=DetectorReport()
    require(try store.record(data:Data("zero".utf8),report:zero,now:day(30)) == .recorded,"zero-result inspected count")
    do { _=try store.record(data:Data([1]),report:DetectorReport(known:-1),now:day(30));fatalError("negative count") } catch { }
    let before=try Data(contentsOf:url)
    try Data("corrupt".utf8).write(to:url)
    do { _=try store.summary(now:day(30));fatalError("corrupt store was overwritten") } catch {}
    require((try Data(contentsOf:url))==Data("corrupt".utf8),"corrupt data preserved")
    try before.write(to:url)
    try store.clear()
    require(!FileManager.default.fileExists(atPath:url.path),"erasure")
    require(try store.summary(now:day(30)).inspected==0,"reset")
    print("PASS: 16 local report, retention, dedup and privacy checks")
 }
}
