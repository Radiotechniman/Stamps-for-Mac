import AppKit
import FotoStempelCore
import SwiftUI

struct StampSwiftUIShape: Shape {
    var kind: StampShapeKind
    var options: StampShapeOptions

    func path(in rect: CGRect) -> Path {
        Path(kind.cgPath(in: rect, options: options))
    }
}

/// Dimmed backdrop with a sharp transparent cutout hole matching the stamp shape.
struct InvertedStampMaskShape: Shape {
    var kind: StampShapeKind
    var options: StampShapeOptions
    var holeRect: CGRect

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addRect(rect)
        path.addPath(Path(kind.cgPath(in: holeRect, options: options)))
        return path
    }
}

/// Classic transparency checkerboard pattern.
struct CheckerboardView: View {
    var tileSize: CGFloat = 10
    var lightColor: Color = Color(white: 0.92)
    var darkColor: Color = Color(white: 0.78)

    var body: some View {
        Canvas { context, size in
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(lightColor))
            let cols = Int(ceil(size.width / tileSize))
            let rows = Int(ceil(size.height / tileSize))
            var darkSquares = Path()
            for row in 0..<rows {
                for col in 0..<cols where (row + col) % 2 == 1 {
                    let rect = CGRect(
                        x: CGFloat(col) * tileSize,
                        y: CGFloat(row) * tileSize,
                        width: tileSize,
                        height: tileSize
                    )
                    darkSquares.addRect(rect)
                }
            }
            context.fill(darkSquares, with: .color(darkColor))
        }
    }
}

/// Captures macOS trackpad/mouse scroll wheel over the canvas for smooth photo or view zooming without blocking drags.
struct ScrollWheelZoomCapture: NSViewRepresentable {
    var onZoomDelta: (CGFloat, Bool) -> Void

    func makeNSView(context: Context) -> ScrollCaptureNSView {
        let view = ScrollCaptureNSView()
        view.onZoomDelta = onZoomDelta
        return view
    }

    func updateNSView(_ nsView: ScrollCaptureNSView, context: Context) {
        nsView.onZoomDelta = onZoomDelta
    }

    final class ScrollCaptureNSView: NSView {
        var onZoomDelta: ((CGFloat, Bool) -> Void)?
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            removeMonitor()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                guard let self, let win = self.window, event.window === win else {
                    return event
                }
                let localPoint = self.convert(event.locationInWindow, from: nil)
                guard self.bounds.contains(localPoint) else {
                    return event
                }
                let delta = event.scrollingDeltaY
                if abs(delta) > 0.01 {
                    let sensitivity: CGFloat = event.hasPreciseScrollingDeltas ? 0.004 : 0.04
                    let isCommand = event.modifierFlags.contains(.command)
                    self.onZoomDelta?(delta * sensitivity, isCommand)
                    return nil
                }
                return event
            }
        }

        private func removeMonitor() {
            if let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
        }

        deinit {
            removeMonitor()
        }
    }
}
