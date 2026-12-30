import AppKit

@main
struct PxlQuietHost {
    @MainActor static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        app.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "PxlQuiet"
        alert.informativeText = "Prototipo antitracking per Apple Mail. Catalogo ampliato di regole locali per immagini di tracking note. Licenza e attribuzioni incluse nelle risorse dell’app. Nessun accesso alla posta, nessuna connessione del prototipo a servizi esterni.\n\nPer attivare: Mail > Impostazioni > Estensioni. Mantieni attiva la protezione nativa della privacy. La copertura non è completa."
        alert.addButton(withTitle: "Chiudi")
        alert.runModal()
    }
}
