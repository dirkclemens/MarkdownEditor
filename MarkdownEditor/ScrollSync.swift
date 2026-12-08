//
//  ScrollSync.swift
//  MarkdownEditor
//
//  Hält Editor und Vorschau in der geteilten Ansicht zeilengenau auf gleicher Höhe.
//  Die Vorschau kennt zu jedem Block seine Quellzeile (`data-line`); dazwischen wird
//  interpoliert. Es führt immer die Seite, die gerade bedient wird, damit sich beide
//  nicht gegenseitig anstoßen.
//

import AppKit
import WebKit

final class ScrollSync: NSObject, WKScriptMessageHandler {
    private enum Side { case editor, preview }

    /// Nur in der geteilten Ansicht und wenn der Nutzer die Kopplung nicht abgeschaltet hat.
    var isEnabled = false {
        didSet {
            if isEnabled && !oldValue { follow() }
        }
    }

    private weak var textView: NSTextView?
    private weak var webView: WKWebView?
    private var observer: NSObjectProtocol?
    private var leading = Side.editor
    /// Der Editor wird gerade von hier aus gescrollt; seine Meldung ist kein Eingriff des Nutzers.
    private var isScrollingEditor = false

    private static let messageName = "scrollSync"
    private static let world = WKContentWorld.defaultClient

    // MARK: Anschließen

    func attach(editor: NSTextView) {
        guard editor !== textView, let clipView = editor.enclosingScrollView?.contentView else { return }
        if let observer { NotificationCenter.default.removeObserver(observer) }
        textView = editor
        clipView.postsBoundsChangedNotifications = true
        observer = NotificationCenter.default.addObserver(
            forName: NSView.boundsDidChangeNotification, object: clipView, queue: nil
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.editorDidScroll() }
        }
        // Ein neuer Editor beginnt oben; eine schon vorhandene Vorschau behält ihre Stelle.
        if webView != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
                self?.previewWasTouched()
                self?.run("window.__mdSync?.report();")
            }
        }
    }

    /// Vor dem Anlegen der Web View aufrufen.
    func configure(_ configuration: WKWebViewConfiguration) {
        let controller = configuration.userContentController
        controller.addUserScript(WKUserScript(source: Self.script, injectionTime: .atDocumentEnd,
                                              forMainFrameOnly: true, in: Self.world))
        controller.add(WeakMessageHandler(self), contentWorld: Self.world, name: Self.messageName)
    }

    func attach(preview: WKWebView) {
        webView = preview
        leading = .editor
    }

    // MARK: Ereignisse

    /// Mausrad, Klick oder Taste in der Vorschau: Ab jetzt folgt der Editor.
    func previewWasTouched() {
        guard isEnabled, leading != .preview, let end = editorEndLine() else { return }
        leading = .preview
        run("window.__mdSync?.setEnd(end);", ["end": end])
    }

    /// Nach neuem Inhalt, neu geladener Seite oder gezeichneten Diagrammen.
    func previewContentDidChange() {
        if leading == .editor { follow() }
    }

    private func editorDidScroll() {
        guard !isScrollingEditor else { return }
        leading = .editor
        follow()
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard isEnabled, leading == .preview, let line = message.body as? Double else { return }
        scrollEditor(to: line)
    }

    // MARK: Vorschau

    /// Bringt die Vorschau auf die oberste Zeile des Editors.
    private func follow() {
        guard isEnabled, let line = editorTopLine(), let end = editorEndLine() else { return }
        leading = .editor
        run("window.__mdSync?.scrollTo(line, end);", ["line": line, "end": end])
    }

    private func run(_ script: String, _ arguments: [String: Any] = [:]) {
        webView?.callAsyncJavaScript(script, arguments: arguments, in: nil, in: Self.world, completionHandler: nil)
    }

    // MARK: Editor

    /// Oberste sichtbare Quellzeile ab 0; der Nachkommateil ist der Anteil innerhalb der Zeile.
    func editorTopLine() -> Double? {
        guard let clipView = textView?.enclosingScrollView?.contentView else { return nil }
        return line(atOffset: clipView.bounds.minY)
    }

    /// Oberste Zeile, wenn der Editor ganz unten steht; 0, wenn er nicht scrollen kann.
    private func editorEndLine() -> Double? {
        guard textView != nil else { return nil }
        return line(atOffset: maxOffset())
    }

    private func maxOffset() -> CGFloat {
        guard let textView, let clipView = textView.enclosingScrollView?.contentView else { return 0 }
        return max(0, textView.frame.height - clipView.bounds.height)
    }

    private func line(atOffset offset: CGFloat) -> Double? {
        guard let textView, let layoutManager = textView.layoutManager,
              let container = textView.textContainer else { return nil }
        let text = textView.string as NSString
        let y = offset - textView.textContainerOrigin.y
        guard y > 0, text.length > 0 else { return 0 }
        let glyph = layoutManager.glyphIndex(for: NSPoint(x: 0, y: y), in: container)
        let index = min(layoutManager.characterIndexForGlyph(at: glyph), text.length - 1)
        let range = text.lineRange(for: NSRange(location: index, length: 0))
        let rect = layoutManager.boundingRect(
            forGlyphRange: layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil),
            in: container)
        // Umbrochene Zeilen sind höher; der Anteil bezieht sich auf die ganze Quellzeile.
        let fraction = rect.height > 0 ? min(max((y - rect.minY) / rect.height, 0), 1) : 0
        var number = 0
        var position = 0
        while position < range.location {
            position = NSMaxRange(text.lineRange(for: NSRange(location: position, length: 0)))
            number += 1
        }
        return Double(number) + Double(fraction)
    }

    private func scrollEditor(to line: Double) {
        guard let textView, let scrollView = textView.enclosingScrollView,
              let layoutManager = textView.layoutManager,
              let container = textView.textContainer else { return }
        let text = textView.string as NSString
        var offset: CGFloat = 0
        if line >= (editorEndLine() ?? 0) {
            offset = maxOffset()
        } else if line > 0, text.length > 0 {
            var position = 0
            for _ in 0..<Int(line) where position < text.length {
                position = NSMaxRange(text.lineRange(for: NSRange(location: position, length: 0)))
            }
            let range = text.lineRange(for: NSRange(location: min(position, text.length), length: 0))
            let rect = layoutManager.boundingRect(
                forGlyphRange: layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil),
                in: container)
            offset = rect.minY + CGFloat(line - line.rounded(.down)) * rect.height + textView.textContainerOrigin.y
        }
        let clipView = scrollView.contentView
        isScrollingEditor = true
        clipView.scroll(to: NSPoint(x: clipView.bounds.minX, y: min(max(offset, 0), maxOffset())))
        scrollView.reflectScrolledClipView(clipView)
        isScrollingEditor = false
    }

    // MARK: JavaScript

    /// Läuft in der JavaScript-Umgebung der App, nicht in der des Dokuments. `end` ist die
    /// oberste Editorzeile am unteren Anschlag; so erreichen beide Seiten gemeinsam das Ende.
    private static let script = """
    (() => {
      let end = 0;
      const margin = 8;
      const maxY = () => Math.max(0, document.documentElement.scrollHeight - window.innerHeight);
      const point = element => ({
        line: Number(element.dataset.line),
        y: element.getBoundingClientRect().top + window.scrollY - margin,
      });

      // Die Stützpunkte vor und hinter `value` (Zeile oder Höhe), gesucht per Bisektion.
      function segment(value, key) {
        const blocks = document.querySelectorAll('#content > [data-line]');
        const bottom = { line: end, y: maxY() };
        // Anfang und Ende gehören auf beiden Seiten zusammen, auch wenn dort ein Block beginnt.
        const valid = p => p.line > 0 && p.line < bottom.line && p.y > 0 && p.y < bottom.y;
        let low = 0, high = blocks.length;
        while (low < high) {
          const middle = (low + high) >> 1;
          if (point(blocks[middle])[key] <= value) low = middle + 1;
          else high = middle;
        }
        let from = { line: 0, y: 0 };
        for (let i = low - 1; i >= 0; i--) {
          const p = point(blocks[i]);
          if (valid(p)) { from = p; break; }
        }
        const next = low < blocks.length ? point(blocks[low]) : bottom;
        return [from, valid(next) ? next : bottom];
      }

      function convert(value, source, target) {
        const [from, to] = segment(value, source);
        const span = to[source] - from[source];
        const part = span > 0 ? Math.min(Math.max((value - from[source]) / span, 0), 1) : 0;
        return from[target] + (to[target] - from[target]) * part;
      }

      function report() {
        if (end <= 0) return;
        const line = window.scrollY >= maxY() - 1 ? end : convert(window.scrollY, 'y', 'line');
        window.webkit.messageHandlers.scrollSync.postMessage(line);
      }

      window.addEventListener('scroll', report, { passive: true });

      window.__mdSync = {
        report,
        setEnd(value) { end = value; },
        scrollTo(line, value) {
          end = value;
          if (end <= 0) return;
          window.scrollTo(window.scrollX, line >= end ? maxY() : convert(line, 'line', 'y'));
        },
      };
    })();
    """
}

/// `WKUserContentController` hält seine Empfänger fest; ohne diesen Umweg entstünde ein Ring.
private final class WeakMessageHandler: NSObject, WKScriptMessageHandler {
    private weak var target: ScrollSync?

    init(_ target: ScrollSync) {
        self.target = target
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        target?.userContentController(userContentController, didReceive: message)
    }
}
