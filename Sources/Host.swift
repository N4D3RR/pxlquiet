
import AppKit
import UniformTypeIdentifiers

@main
struct PxlQuietHost {
    @MainActor static func main() {
        let bundle=Bundle.main
        guard let rulesURL=bundle.url(forResource:"rules",withExtension:"json"),
              let catalogURL=bundle.url(forResource:"catalog",withExtension:"json"),
              let d1=try? Data(contentsOf:rulesURL),let d2=try? Data(contentsOf:catalogURL),
              let rules=try? DetectorCatalog.load(rules:d1,catalog:d2) else {
            if CommandLine.arguments.contains("--self-test") {print("FAIL: resources");exit(1)}
            let a=NSAlert();a.messageText="Catalogo non disponibile";a.runModal();return
        }
        let inspector=MessageInspector(detector:HTMLDetector(rules:rules))
        let demoURL=bundle.url(forResource:"InspectorDemo",withExtension:"eml")
        if CommandLine.arguments.contains("--self-test") {
            guard let demoURL,let data=try? Data(contentsOf:demoURL) else {print("FAIL: demo fixture");exit(1)}
            let r=inspector.inspect(data)
            guard r.status == .analyzed,r.report?.known == 1,r.report?.suspected == 1,
                  r.report?.vendors["GitHub"] == 1 else {print("FAIL: demo result");exit(1)}
            print("PASS: packaged app demo, one catalog match and one suspected pixel")
            return
        }
        let app=NSApplication.shared
        app.setActivationPolicy(.regular)
        app.activate(ignoringOtherApps:true)
        while true {
            let alert=NSAlert()
            alert.messageText="PxlQuiet 0.3"
            alert.informativeText="Protezione automatica: 293 regole locali in Apple Mail.\n\nIspettore facoltativo: analizza un file .eml o .html che scegli tu, senza connessione, archiviazione o modifica del messaggio. Rilevamenti stimati, non eventi di blocco. I messaggi firmati o cifrati riconosciuti non vengono analizzati."
            alert.addButton(withTitle:"Analizza file…")
            alert.addButton(withTitle:"Chiudi")
            alert.addButton(withTitle:"Prova la demo")
            switch alert.runModal() {
            case .alertFirstButtonReturn:
                let panel=NSOpenPanel()
                panel.title="Scegli un messaggio esportato o HTML"
                panel.canChooseFiles=true;panel.canChooseDirectories=false;panel.allowsMultipleSelection=false
                panel.allowedContentTypes=[UTType(filenameExtension:"eml") ?? .data,.html]
                guard panel.runModal() == .OK,let url=panel.url else {continue}
                let accessed=url.startAccessingSecurityScopedResource()
                defer {if accessed {url.stopAccessingSecurityScopedResource()}}
                do {
                    let ext=url.pathExtension.lowercased()
                    guard ["eml","html","htm"].contains(ext) else {show("Formato non supportato","Seleziona un file EML o HTML.");continue}
                    let info=try url.resourceValues(forKeys:[.isRegularFileKey,.fileSizeKey])
                    guard info.isRegularFile==true,let s=info.fileSize,s<=MessageInspector.maxBytes else {show("File troppo grande","Massimo 8 MB (2 MB di HTML decodificato).");continue}
                    let handle=try FileHandle(forReadingFrom:url)
                    defer {try? handle.close()}
                    let bytes=try handle.read(upToCount:MessageInspector.maxBytes+1) ?? Data()
                    if ext=="eml" {display(inspector.inspect(bytes))}
                    else if bytes.count<=2_000_000,let html=String(data:bytes,encoding:.utf8) {display(.init(status:.analyzed,report:inspector.detector.analyze(html)))}
                    else {show("File non supportato","Serve HTML UTF-8 fino a 2 MB.")}
                } catch {show("Impossibile leggere il file","Il file non è stato modificato.")}
            case .alertThirdButtonReturn:
                if let demoURL,let bytes=try? Data(contentsOf:demoURL) {display(inspector.inspect(bytes))}
                else {show("Demo non disponibile","Il file dimostrativo non è disponibile.")}
            default:return
            }
        }
    }

    @MainActor static func show(_ title:String,_ detail:String){
        let result=NSAlert();result.messageText=title;result.informativeText=detail;result.addButton(withTitle:"OK");result.runModal()
    }
    @MainActor static func display(_ inspection:MessageInspection) {
        switch inspection.status {
        case .protected:show("Messaggio protetto","Messaggio firmato o cifrato: escluso dall'analisi.");return
        case .noHTML:show("Nessuna parte HTML","Non è presente un corpo HTML analizzabile.");return
        case .unsupported:show("Formato non supportato","L'analisi non è affidabile per questa struttura MIME. Non è stato modificato nulla.");return
        case .tooLarge:show("File troppo grande","Il messaggio supera il limite di analisi.");return
        case .analyzed:break
        }
        guard let r=inspection.report else {return}
        let labels=r.vendors.sorted{$0.value==$1.value ? $0.key<$1.key : $0.value>$1.value}.prefix(15).map{"\($0.key): \($0.value)"}.joined(separator:"\n")
        let detail="Corrispondenze con il catalogo: \(r.known)\nPixel sospetti: \(r.suspected)\n\(labels.isEmpty ? "" : "\nServizi associati alle regole:\n"+labels+"\n")\n"+(r.truncated ? "Analisi incompleta: raggiunto il limite. " : "")+"I risultati indicano corrispondenze e ipotesi; non garantiscono l'assenza di altri tracker e non rappresentano richieste bloccate. Nessun contenuto è stato salvato."
        show("Risultato dell'analisi locale",detail)
    }
}
