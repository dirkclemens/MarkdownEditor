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
        license: "PolyForm Noncommercial 1.0.0",
        publisher: "adcore.de",
        copyright: "© 2026 Dirk Clemens"
    )
}
