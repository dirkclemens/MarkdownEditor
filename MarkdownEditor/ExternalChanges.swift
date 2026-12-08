//
//  ExternalChanges.swift
//  MarkdownEditor
//
//  Lädt ein Dokument neu, wenn eine andere Anwendung die Datei geändert hat
//  (abschaltbar in den Einstellungen). Bei eigenen ungesicherten Änderungen wird
//  vorher gefragt.
//

import AppKit
import SwiftUI

/// Beobachtet die Datei des Dokuments, das im selben Fenster angezeigt wird.
struct ExternalChangeWatcher: NSViewRepresentable {
    /// Aktueller Text des Dokuments.
    let text: String

    func makeNSView(context: Context) -> WatcherView { WatcherView() }

    func updateNSView(_ nsView: WatcherView, context: Context) {
        nsView.text = text
    }

    final class WatcherView: NSView {
        var text = ""
        private var timer: Timer?
        /// Neuer Änderungszeitpunkt, der beim letzten Durchlauf aufgefallen ist.
        private var pendingDate: Date?
        private var isAsking = false

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            timer?.invalidate()
            timer = nil
            guard window != nil else { return }
            // Regelmäßig nachsehen statt Dateiereignisse zu abonnieren: Viele Programme
            // sichern, indem sie die Datei ersetzen, und auf Netzlaufwerken fehlen Ereignisse.
            let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated { self?.check() }
            }
            timer.tolerance = 0.2
            RunLoop.main.add(timer, forMode: .common)
            self.timer = timer
        }

        private func check() {
            guard UserDefaults.standard.bool(forKey: SettingsKey.reloadExternalChanges),
                  !isAsking,
                  let window, window.attachedSheet == nil,
                  let document = NSDocumentController.shared.document(for: window),
                  let url = document.fileURL,
                  let date = modificationDate(of: url),
                  date != document.fileModificationDate
            else {
                pendingDate = nil
                return
            }
            // Erst beim nächsten Durchlauf handeln: Dann ist die andere Anwendung mit dem
            // Schreiben fertig, und ein eigener Sicherungsvorgang ist abgeschlossen.
            guard date == pendingDate else {
                pendingDate = date
                return
            }
            pendingDate = nil

            guard let data = try? Data(contentsOf: url),
                  let diskText = String(data: data, encoding: .utf8)
            else { return }

            if diskText == text {
                // Nur der Zeitstempel ist neu.
                document.fileModificationDate = date
            } else if document.isDocumentEdited || document.hasUnautosavedChanges {
                ask(about: document, at: url, modified: date, in: window)
            } else {
                reload(document, from: url)
            }
        }

        private func modificationDate(of url: URL) -> Date? {
            let path = url.resolvingSymlinksInPath().path
            return (try? FileManager.default.attributesOfItem(atPath: path))?[.modificationDate] as? Date
        }

        private func reload(_ document: NSDocument, from url: URL) {
            do {
                try document.revert(toContentsOf: url, ofType: document.fileType ?? "net.daringfireball.markdown")
            } catch {
                document.presentError(error)
            }
        }

        private func ask(about document: NSDocument, at url: URL, modified date: Date, in window: NSWindow) {
            let alert = NSAlert()
            alert.messageText = String(localized: "“\(url.lastPathComponent)” was changed by another application.")
            alert.informativeText = String(localized: "You have unsaved changes. If you reload the file, they are lost.")
            alert.addButton(withTitle: String(localized: "Keep My Version"))
            alert.addButton(withTitle: String(localized: "Reload")).hasDestructiveAction = true
            isAsking = true
            alert.beginSheetModal(for: window) { [weak self] response in
                MainActor.assumeIsolated {
                    self?.isAsking = false
                    if response == .alertSecondButtonReturn {
                        self?.reload(document, from: url)
                    } else {
                        // Die eigene Fassung gilt: beim nächsten Sichern nicht erneut warnen.
                        document.fileModificationDate = date
                    }
                }
            }
        }
    }
}
