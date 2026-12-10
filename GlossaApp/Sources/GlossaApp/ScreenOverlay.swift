import AppKit
import CoreGraphics
import GlossaIntegration
import GlossaTranslation

// Replaces the overlay only after a new translation succeeds. Windows do not
// take keyboard focus or intercept clicks in the source application.
@MainActor
final class ScreenOverlay: OverlayPresenting {
    private var panels: [NSPanel] = []

    func show(_ items: [TranslatedItem]) async throws {
        guard !Task.isCancelled else { return }
        await clear()
        guard !Task.isCancelled else { return }
        let primary = NSScreen.screens.first { screen in
            (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == CGMainDisplayID()
        } ?? NSScreen.screens.first
        guard let primary else { return }
        // Use the same coordinate system as the OCR rectangles. Sort by
        // reading position so adjacent lines can limit overlay expansion.
        let entries = items.compactMap { item -> (text: String, rect: CGRect)? in
            let text = item.translatedText.trimmingCharacters(in: .whitespacesAndNewlines)
            let box = item.boundingBox
            guard !text.isEmpty, box.width > 0, box.height > 0,
                  box.minX.isFinite, box.minY.isFinite, box.width.isFinite, box.height.isFinite else { return nil }
            return (text, CGRect(x: box.minX, y: primary.frame.maxY - box.maxY,
                                 width: box.width, height: box.height))
        }.sorted {
            if $0.rect.maxY != $1.rect.maxY { return $0.rect.maxY > $1.rect.maxY }
            return $0.rect.minX < $1.rect.minX
        }
        var displayed = Set<String>()
        for (index, entry) in entries.enumerated() {
            let text = entry.text
            let box = entry.rect
            let key = "\(box.minX),\(box.minY),\(box.width),\(box.height):\(text)"
            guard displayed.insert(key).inserted else { continue }
            guard let screen = NSScreen.screens.first(where: { $0.frame.contains(CGPoint(x: box.midX, y: box.midY)) }) else { continue }
            let bounds = screen.frame
            let x = max(bounds.minX, box.minX - 2)
            let top = min(bounds.maxY, box.maxY + 2)
            let padding: CGFloat = 3
            let verticalPadding: CGFloat = 1
            let paragraph = NSMutableParagraphStyle()
            paragraph.lineBreakMode = .byWordWrapping
            let font = NSFont.systemFont(ofSize: max(14, min(22, box.height * 0.9)), weight: .medium)
            let attributed = NSAttributedString(string: text, attributes: [
                .font: font, .foregroundColor: NSColor.white, .paragraphStyle: paragraph
            ])
            // Allow extra width only until the next recognized line on the
            // same row. This avoids covering neighboring browser tabs.
            var right = bounds.maxX
            for (otherIndex, other) in entries.enumerated() where otherIndex != index {
                let r = other.rect
                let overlap = min(box.maxY, r.maxY) - max(box.minY, r.minY)
                if overlap > min(box.height, r.height) * 0.35, r.minX >= box.maxX {
                    right = min(right, r.minX - 2)
                }
            }
            let naturalWidth = ceil(attributed.size().width) + 2 * padding
            let maxWidth = min(bounds.maxX - x, max(box.maxX - x, right - x))
            let width = min(maxWidth, max(box.maxX - x + 2, naturalWidth))
            guard width > 2 * padding else { continue }
            let textWidth = width - 2 * padding
            let measured = attributed.boundingRect(
                with: NSSize(width: textWidth, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading]
            )
            // Wrap into available vertical space, without deliberately
            // covering the next recognized text line on a dense PDF page.
            var bottom = bounds.minY
            for (otherIndex, other) in entries.enumerated() where otherIndex != index {
                let r = other.rect
                if r.maxY <= box.minY, r.maxX > x, r.minX < x + width {
                    bottom = max(bottom, r.maxY + 1)
                }
            }
            let desiredHeight = max(top - box.minY + 2, ceil(measured.height) + 2 * verticalPadding)
            let lineHeight = ceil(font.ascender - font.descender + font.leading) + 2 * verticalPadding
            let height = min(top - bounds.minY, max(top - box.minY, lineHeight, min(desiredHeight, top - bottom)))
            guard height > 2 * verticalPadding else { continue }
            let frame = NSRect(x: x, y: top - height, width: width, height: height)
            let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
            panel.isReleasedWhenClosed = false
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = false
            panel.ignoresMouseEvents = true
            panel.hidesOnDeactivate = false
            panel.level = .floating
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]

            let background = OverlayTextView(frame: NSRect(origin: .zero, size: frame.size), text: attributed, padding: padding, verticalPadding: verticalPadding)
            panel.contentView = background
            panel.orderFrontRegardless()
            panels.append(panel)
        }
    }

    func clear() async {
        for panel in panels { panel.orderOut(nil) }
        panels.removeAll()
    }
}

// Draw with the same attributed string used for measurement. This avoids
// the extra internal insets of a wrapping NSTextField.
@MainActor
private final class OverlayTextView: NSView {
    private let text: NSAttributedString
    private let padding: CGFloat
    private let verticalPadding: CGFloat

    init(frame: NSRect, text: NSAttributedString, padding: CGFloat, verticalPadding: CGFloat) {
        self.text = text
        self.padding = padding
        self.verticalPadding = verticalPadding
        super.init(frame: frame)
    }

    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        NSColor(white: 0.075, alpha: 1).setFill()
        NSBezierPath(rect: bounds).fill()
        let rect = bounds.insetBy(dx: padding, dy: verticalPadding)
        text.draw(with: rect, options: [.usesLineFragmentOrigin, .usesFontLeading, .truncatesLastVisibleLine])
    }
}
