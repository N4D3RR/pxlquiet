
import Foundation

@main struct InspectCLI {
    static func main() {
        let args=CommandLine.arguments
        guard args.count==4 else {
            print("Usage: inspect <rules.json> <catalog.json> <decoded.html>")
            exit(2)
        }
        do {
            let rules=try DetectorCatalog.load(
                rules:Data(contentsOf:URL(fileURLWithPath:args[1])),
                catalog:Data(contentsOf:URL(fileURLWithPath:args[2])))
            let url=URL(fileURLWithPath:args[3])
            let values=try url.resourceValues(forKeys:[.isRegularFileKey,.fileSizeKey])
            guard values.isRegularFile == true, let size=values.fileSize, size<=2_000_000 else {
                print("Input skipped: expected a regular HTML file up to 2 MB.")
                exit(2)
            }
            guard let html=String(data:try Data(contentsOf:url),encoding:.utf8) else {
                print("Input skipped: expected UTF-8 decoded HTML, not raw MIME.")
                exit(2)
            }
            let report=HTMLDetector(rules:rules).analyze(html)
            let json=JSONEncoder()
            json.outputFormatting=[.prettyPrinted,.sortedKeys]
            print(String(decoding:try json.encode(report),as:UTF8.self))
        } catch { print("Inspection failed: \(type(of:error))");exit(1) }
    }
}
