import AboutKit
import Foundation

extension AboutConfiguration {
    /// Contents of the “About MarkdownEditor” window (AboutKit).
    static let app = AboutConfiguration(
        tagline: "A fast, native Markdown editor for macOS – with live preview, syntax highlighting and themes.",
        links: [
            .sourceCode(URL(string: "https://github.com/dirkclemens/MarkdownEditor")!),
            .website(URL(string: "https://www.adcore.de/public/MarkdownEditor/landing.html")!),
            .feedback(URL(string: "https://github.com/dirkclemens/MarkdownEditor/issues")!)
        ],
        // Mermaid zeichnet die Diagramme der Vorschau; DOMPurify steckt in mermaid.min.js.
        // Versionen beim Aktualisieren von Mermaid/mermaid.min.js mitziehen.
        credits: [
            AboutCredit(name: "Mermaid", version: "12.4.1", license: "MIT License",
                        url: URL(string: "https://github.com/mermaid-js/mermaid")),
            AboutCredit(name: "DOMPurify", version: "3.4.17", license: "Apache License 2.0 / Mozilla Public License 2.0",
                        url: URL(string: "https://github.com/cure53/DOMPurify")),
            AboutCredit(name: "elkjs", version: "0.12.0", license: "Eclipse Public License 2.0",
                        url: URL(string: "https://github.com/kieler/elkjs")),
            // Alle in mermaid.min.js enthaltenen Bibliotheken mit ihren Lizenztexten.
            AboutCredit(name: String(localized: "All libraries in Mermaid"), license: String(localized: "License texts"),
                        url: Bundle.main.url(forResource: "mermaid-THIRD-PARTY-NOTICES", withExtension: "txt"))
        ],
        license: "PolyForm Noncommercial 1.0.0",
        publisher: "adcore.de",
        copyright: "© 2026 Dirk Clemens"
    )
}
