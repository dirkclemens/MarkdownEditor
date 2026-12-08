//
//  MarkdownEditorApp.swift
//  MarkdownEditor
//
//  Created by Dirk Clemens on 20.10.25.
//

import AboutKit
import SwiftUI
import UpdateKit

@main
struct MarkdownEditorApp: App {
    init() {
        SettingsKey.migrateSandboxPreferences()
        SettingsKey.registerDefaults()
        Updater.shared.start(.app)
    }

    var body: some Scene {
        DocumentGroup(newDocument: MarkdownEditorDocument()) { file in
            ContentView(document: file.$document, fileURL: file.fileURL)
        }
        .commands {
            // Bearbeiten › Suchen: Suchen, Suchen und Ersetzen, Weitersuchen, Auswahl suchen
            FindCommands()
            AboutCommands(configuration: .app)
            UpdateCommands()
        }

        Settings {
            SettingsView()
        }
    }
}
