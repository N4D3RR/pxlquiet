import AppKit

@main
struct PxlQuietHost {
    @MainActor static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        app.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "PxlQuiet"
        alert.informativeText = "Prototipo antitracking per Apple Mail. 12 regole locali per immagini di tracking note. Nessun accesso alla posta, nessuna connessione del prototipo a servizi esterni.\n\nPer attivare: Mail > Impostazioni > Estensioni. Mantieni attiva la protezione nativa della privacy. La copertura non è completa."
        alert.addButton(withTitle: "Chiudi")
        alert.runModal()
    }
}
