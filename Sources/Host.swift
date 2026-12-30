
import AppKit
import UniformTypeIdentifiers
import MailKit

@main
struct PxlQuietHost {
    static let restartGuidance = "Dopo aver attivato o riattivato PxlQuiet in Mail > Impostazioni > Estensioni, esci completamente da Mail (⌘Q) e riaprilo. La semplice spunta non garantisce che le regole siano già applicate."
    static let extensionIdentifier = "it.nader.pxlquiet.blocker"

    @MainActor static func requestRuleReload() {
        // Request only the declared content rules, never reload real visible emails.
        MEExtensionManager.reloadContentBlocker(withIdentifier: extensionIdentifier, completionHandler: nil)
        // Always show restart instructions even if Mail throttles or never answers.
        show("Riavvio di Mail richiesto", restartGuidance)
    }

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
            let temp=FileManager.default.temporaryDirectory.appendingPathComponent("pxlquiet-packaged-report-"+UUID().uuidString,isDirectory:true)
            defer {try? FileManager.default.removeItem(at:temp)}
            let testStore=LocalReportStore(fileURL:temp.appendingPathComponent("stats.json"))
            do {
                guard let report=r.report,try testStore.record(data:data,report:report) == .recorded,
                      try testStore.record(data:data,report:report) == .duplicate,
                      try testStore.summary().inspected==1 else {print("FAIL: packaged report");exit(1)}
                try testStore.clear()
                guard try testStore.summary().inspected==0 else {print("FAIL: packaged erase");exit(1)}
            } catch {print("FAIL: packaged report storage");exit(1)}
            guard restartGuidance.contains("⌘Q"),restartGuidance.contains("riaprilo") else {print("FAIL: restart guidance");exit(1)}
            print("PASS: packaged app demo, opt-in report dedup/erase and restart guidance")
            return
        }
        let store=LocalReportStore.standard()
        _ = try? store?.summary() // Prune expired records when the app is opened.
        let app=NSApplication.shared
        app.setActivationPolicy(.regular)
        app.activate(ignoringOtherApps:true)
        while true {
            let alert=NSAlert()
            alert.messageText="PxlQuiet 0.5.1"
            alert.informativeText="Protezione automatica: \(rules.count) regole locali in Apple Mail.\n\n\(restartGuidance)\n\nIspettore facoltativo: analizza un file .eml o .html che scegli tu, senza connessioni o modifica del messaggio. Solo se scegli Registra viene salvato un conteggio locale per il report di 30 giorni. Rilevamenti stimati, non eventi di blocco. I messaggi firmati o cifrati riconosciuti non vengono analizzati."
            alert.addButton(withTitle:"Analizza file…")
            alert.addButton(withTitle:"Report 30 giorni")
            alert.addButton(withTitle:"Prova la demo")
            alert.addButton(withTitle:"Riapplica blocchi…")
            alert.addButton(withTitle:"Chiudi")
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
                    if ext=="eml" {display(inspector.inspect(bytes),recordData:bytes,store:store)}
                    else if bytes.count<=2_000_000,let html=String(data:bytes,encoding:.utf8) {display(.init(status:.analyzed,report:inspector.detector.analyze(html)),recordData:bytes,store:store)}
                    else {show("File non supportato","Serve HTML UTF-8 fino a 2 MB.")}
                } catch {show("Impossibile leggere il file","Il file non è stato modificato.")}
            case .alertSecondButtonReturn:
                dashboard(store)
            case .alertThirdButtonReturn:
                if let demoURL,let bytes=try? Data(contentsOf:demoURL) {display(inspector.inspect(bytes))}
                else {show("Demo non disponibile","Il file dimostrativo non è disponibile.")}
            case NSApplication.ModalResponse(rawValue:1003):
                requestRuleReload()
            default:return
            }
        }
    }

    @MainActor static func show(_ title:String,_ detail:String){
        let result=NSAlert();result.messageText=title;result.informativeText=detail;result.addButton(withTitle:"OK");result.runModal()
    }
    @MainActor static func display(_ inspection:MessageInspection,recordData:Data?=nil,store:LocalReportStore?=nil) {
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
        let result=NSAlert()
        result.messageText="Risultato dell'analisi locale"
        result.informativeText=detail
        result.addButton(withTitle:"Chiudi")
        let canRecord = !r.truncated && recordData != nil && store != nil
        if canRecord {result.addButton(withTitle:"Registra nel report")}
        if result.runModal() == .alertSecondButtonReturn,canRecord,let recordData,let store {
            do {
                switch try store.record(data:recordData,report:r) {
                case .recorded:show("Registrato","Salvati soltanto i conteggi e un'impronta locale HMAC per evitare duplicati; nessun contenuto o URL.")
                case .duplicate:show("Già registrato","Questo stesso file è già presente nel periodo di 30 giorni.")
                case .incomplete:show("Non registrato","L'analisi incompleta non viene inclusa nel report.")
                }
            } catch {show("Report non disponibile","Non è stato possibile aggiornare l'archivio locale. Il messaggio non è stato modificato.")}
        }
    }
    @MainActor static func dashboard(_ store:LocalReportStore?) {
        guard let store else {show("Report non disponibile","Cartella locale non disponibile.");return}
        let result=NSAlert();result.messageText="Report locale - 30 giorni"
        do {
            let r=try store.summary()
            let labels=r.vendorLabels.sorted{$0.value==$1.value ? $0.key<$1.key : $0.value>$1.value}.prefix(15).map{"\($0.key): \($0.value)"}.joined(separator:"\n")
            result.informativeText="File registrati: \(r.inspected)\nCorrispondenze con il catalogo: \(r.catalogMatches)\nPixel sospetti: \(r.suspectedPixels)\n"+(labels.isEmpty ? "" : "\nServizi associati alle regole:\n"+labels+"\n")+"\nSolo file registrati manualmente. Duplicati per contenuto identico, periodo di 30 giorni UTC; scadenza applicata all'apertura. Non sono eventi di blocco."
        } catch {result.informativeText="Report non leggibile. I dati non saranno sovrascritti automaticamente; puoi cancellarli se desideri ripartire."}
        result.addButton(withTitle:"Chiudi")
        result.addButton(withTitle:"Cancella report…")
        if result.runModal() == .alertSecondButtonReturn {
            let confirm=NSAlert();confirm.messageText="Cancellare il report locale?"
            confirm.informativeText="Elimina statistiche e chiave di deduplicazione. I tuoi messaggi e il blocco antitracking non verranno modificati."
            confirm.addButton(withTitle:"Annulla");confirm.addButton(withTitle:"Cancella")
            if confirm.runModal() == .alertSecondButtonReturn {
                do {try store.clear();show("Report cancellato","L'archivio delle statistiche locali è stato eliminato.")}
                catch {show("Impossibile cancellare","Non è stato possibile rimuovere l'archivio locale.")}
            }
        }
    }
}
