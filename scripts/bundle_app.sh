#!/bin/zsh
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
APP_NAME="Stamps"
BUILD_DIR="$PROJECT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

cd "$PROJECT_DIR"

echo "Building release binary for $APP_NAME..."
swift build --disable-sandbox -c release

BIN_PATH="$PROJECT_DIR/.build/release/$APP_NAME"
if [[ ! -f "$BIN_PATH" ]]; then
  BIN_PATH="$(swift build --disable-sandbox -c release --show-bin-path)/$APP_NAME"
fi

echo "Creating .app bundle at $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"
cp "$PROJECT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

# Generate rich macOS AppIcon.icns + PNG preview directly in Swift
ICON_SRC="$BUILD_DIR/make_icon.swift"
ICON_BIN="$BUILD_DIR/make_icon"
PREVIEW_PNG="$BUILD_DIR/AppIcon_preview.png"
rm -rf "$ICON_SRC" "$ICON_BIN" "$PREVIEW_PNG"

cat > "$ICON_SRC" <<'EOF'
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let outputICNS = CommandLine.arguments[1]
let previewPNG = CommandLine.arguments[2]

let chunks: [(String, Int)] = [
    ("icp4", 16),
    ("icp5", 32),
    ("icp6", 64),
    ("ic07", 128),
    ("ic08", 256),
    ("ic09", 512),
    ("ic10", 1024)
]

func makePerforatedStampPath(rect: CGRect, notchesX: Int, notchesY: Int, notchRadius: CGFloat) -> CGPath {
    let path = CGMutablePath()
    let stepX = rect.width / CGFloat(notchesX)
    let stepY = rect.height / CGFloat(notchesY)

    path.move(to: CGPoint(x: rect.minX, y: rect.minY))

    for i in 0..<notchesX {
        let cx = rect.minX + (CGFloat(i) + 0.5) * stepX
        path.addLine(to: CGPoint(x: cx - notchRadius, y: rect.minY))
        path.addArc(center: CGPoint(x: cx, y: rect.minY), radius: notchRadius, startAngle: .pi, endAngle: 0, clockwise: true)
    }
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))

    for j in 0..<notchesY {
        let cy = rect.minY + (CGFloat(j) + 0.5) * stepY
        path.addLine(to: CGPoint(x: rect.maxX, y: cy - notchRadius))
        path.addArc(center: CGPoint(x: rect.maxX, y: cy), radius: notchRadius, startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: true)
    }
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))

    for i in stride(from: notchesX - 1, through: 0, by: -1) {
        let cx = rect.minX + (CGFloat(i) + 0.5) * stepX
        path.addLine(to: CGPoint(x: cx + notchRadius, y: rect.maxY))
        path.addArc(center: CGPoint(x: cx, y: rect.maxY), radius: notchRadius, startAngle: 0, endAngle: .pi, clockwise: true)
    }
    path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))

    for j in stride(from: notchesY - 1, through: 0, by: -1) {
        let cy = rect.minY + (CGFloat(j) + 0.5) * stepY
        path.addLine(to: CGPoint(x: rect.minX, y: cy + notchRadius))
        path.addArc(center: CGPoint(x: rect.minX, y: cy), radius: notchRadius, startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: true)
    }

    path.closeSubpath()
    return path
}

func makeStarPath(center: CGPoint, outerR: CGFloat, innerR: CGFloat, points: Int = 5) -> CGPath {
    let path = CGMutablePath()
    for i in 0..<(points * 2) {
        let r = (i % 2 == 0) ? outerR : innerR
        let angle = CGFloat.pi / 2.0 + CGFloat(i) * (CGFloat.pi / CGFloat(points))
        let pt = CGPoint(x: center.x + cos(angle) * r, y: center.y + sin(angle) * r)
        if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
    }
    path.closeSubpath()
    return path
}

func renderIconImage(size: Int) -> CGImage? {
    let s = CGFloat(size)
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    guard let ctx = CGContext(
        data: nil,
        width: size,
        height: size,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: cs,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { return nil }

    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high

    let inset = s * 0.092
    let bgRect = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
    let corner = bgRect.width * 0.225
    let bgPath = CGPath(roundedRect: bgRect, cornerWidth: corner, cornerHeight: corner, transform: nil)

    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -s * 0.018),
        blur: s * 0.038,
        color: CGColor(red: 0, green: 0, blue: 0, alpha: 0.34)
    )
    ctx.addPath(bgPath)
    ctx.setFillColor(CGColor(red: 0.12, green: 0.24, blue: 0.56, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(bgPath)
    ctx.clip()

    let bgGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 0.10, green: 0.58, blue: 0.88, alpha: 1.0),
            CGColor(red: 0.16, green: 0.31, blue: 0.78, alpha: 1.0),
            CGColor(red: 0.26, green: 0.18, blue: 0.62, alpha: 1.0)
        ] as CFArray,
        locations: [0.0, 0.55, 1.0]
    )!
    ctx.drawLinearGradient(
        bgGrad,
        start: CGPoint(x: bgRect.minX, y: bgRect.maxY),
        end: CGPoint(x: bgRect.maxX, y: bgRect.minY),
        options: []
    )

    let glow = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 1, green: 1, blue: 1, alpha: 0.24),
            CGColor(red: 1, green: 1, blue: 1, alpha: 0.0)
        ] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawRadialGradient(
        glow,
        startCenter: CGPoint(x: s * 0.28, y: s * 0.80),
        startRadius: 0,
        endCenter: CGPoint(x: s * 0.28, y: s * 0.80),
        endRadius: s * 0.55,
        options: []
    )

    ctx.saveGState()
    ctx.translateBy(x: s * 0.50, y: s * 0.50)
    ctx.rotate(by: -0.075)

    let stampW = s * 0.58
    let stampH = s * 0.60
    let stampRect = CGRect(x: -stampW / 2, y: -stampH / 2, width: stampW, height: stampH)
    let notchR = s * 0.024
    let stampPath = makePerforatedStampPath(rect: stampRect, notchesX: 7, notchesY: 7, notchRadius: notchR)

    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -s * 0.022),
        blur: s * 0.048,
        color: CGColor(red: 0.03, green: 0.05, blue: 0.18, alpha: 0.45)
    )
    ctx.addPath(stampPath)
    ctx.setFillColor(CGColor(red: 0.99, green: 0.985, blue: 0.97, alpha: 1.0))
    ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(stampPath)
    ctx.clip()
    let paperGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 1.0, green: 1.0, blue: 1.0, alpha: 1.0),
            CGColor(red: 0.94, green: 0.95, blue: 0.98, alpha: 1.0)
        ] as CFArray,
        locations: [0.0, 1.0]
    )!
    ctx.drawLinearGradient(
        paperGrad,
        start: CGPoint(x: 0, y: stampRect.maxY),
        end: CGPoint(x: 0, y: stampRect.minY),
        options: []
    )
    ctx.restoreGState()

    let photoInset = s * 0.062
    let photoRect = stampRect.insetBy(dx: photoInset, dy: photoInset)
    let photoRadius = s * 0.026
    let photoPath = CGPath(roundedRect: photoRect, cornerWidth: photoRadius, cornerHeight: photoRadius, transform: nil)

    ctx.saveGState()
    ctx.addPath(photoPath)
    ctx.clip()

    let skyGrad = CGGradient(
        colorsSpace: cs,
        colors: [
            CGColor(red: 1.00, green: 0.44, blue: 0.36, alpha: 1.0),
            CGColor(red: 1.00, green: 0.72, blue: 0.30, alpha: 1.0),
            CGColor(red: 0.99, green: 0.89, blue: 0.56, alpha: 1.0)
        ] as CFArray,
        locations: [0.0, 0.55, 1.0]
    )!
    ctx.drawLinearGradient(
        skyGrad,
        start: CGPoint(x: photoRect.midX, y: photoRect.maxY),
        end: CGPoint(x: photoRect.midX, y: photoRect.minY),
        options: []
    )

    let sunCenter = CGPoint(x: photoRect.minX + photoRect.width * 0.68, y: photoRect.minY + photoRect.height * 0.68)
    let sunR = photoRect.width * 0.16
    ctx.setFillColor(CGColor(red: 1.0, green: 0.97, blue: 0.84, alpha: 0.95))
    ctx.addArc(center: sunCenter, radius: sunR, startAngle: 0, endAngle: .pi * 2, clockwise: false)
    ctx.fillPath()

    let backMtn = CGMutablePath()
    backMtn.move(to: CGPoint(x: photoRect.minX - 4, y: photoRect.minY))
    backMtn.addLine(to: CGPoint(x: photoRect.minX + photoRect.width * 0.34, y: photoRect.minY + photoRect.height * 0.52))
    backMtn.addLine(to: CGPoint(x: photoRect.minX + photoRect.width * 0.72, y: photoRect.minY + photoRect.height * 0.24))
    backMtn.addLine(to: CGPoint(x: photoRect.maxX + 4, y: photoRect.minY))
    backMtn.closeSubpath()
    ctx.addPath(backMtn)
    ctx.setFillColor(CGColor(red: 0.38, green: 0.23, blue: 0.56, alpha: 0.95))
    ctx.fillPath()

    let frontMtn = CGMutablePath()
    frontMtn.move(to: CGPoint(x: photoRect.minX - 4, y: photoRect.minY))
    frontMtn.addLine(to: CGPoint(x: photoRect.minX + photoRect.width * 0.20, y: photoRect.minY + photoRect.height * 0.30))
    frontMtn.addLine(to: CGPoint(x: photoRect.minX + photoRect.width * 0.66, y: photoRect.minY + photoRect.height * 0.45))
    frontMtn.addLine(to: CGPoint(x: photoRect.maxX + 4, y: photoRect.minY + photoRect.height * 0.14))
    frontMtn.addLine(to: CGPoint(x: photoRect.maxX + 4, y: photoRect.minY))
    frontMtn.closeSubpath()
    ctx.addPath(frontMtn)
    ctx.setFillColor(CGColor(red: 0.16, green: 0.14, blue: 0.38, alpha: 1.0))
    ctx.fillPath()

    let starCenter = CGPoint(x: photoRect.midX, y: photoRect.midY)
    let starPath = makeStarPath(center: starCenter, outerR: photoRect.width * 0.36, innerR: photoRect.width * 0.17, points: 5)

    let maskPath = CGMutablePath()
    maskPath.addRect(photoRect)
    maskPath.addPath(starPath)
    ctx.addPath(maskPath)
    ctx.setFillColor(CGColor(red: 0.06, green: 0.08, blue: 0.18, alpha: 0.32))
    ctx.fillPath(using: .evenOdd)

    ctx.addPath(starPath)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.96))
    ctx.setLineWidth(max(1.0, s * 0.011))
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    ctx.setLineDash(phase: 0, lengths: [s * 0.022, s * 0.018])
    ctx.strokePath()

    ctx.restoreGState()
    ctx.restoreGState()

    ctx.setLineDash(phase: 0, lengths: [])
    ctx.addPath(bgPath)
    ctx.setStrokeColor(CGColor(red: 1, green: 1, blue: 1, alpha: 0.22))
    ctx.setLineWidth(max(1.0, s * 0.008))
    ctx.strokePath()

    ctx.restoreGState()
    return ctx.makeImage()
}

func encodePNG(_ image: CGImage) -> Data? {
    let data = NSMutableData()
    guard let dest = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
        return nil
    }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { return nil }
    return data as Data
}

var body = Data()
for (tag, size) in chunks {
    guard let img = renderIconImage(size: size), let png = encodePNG(img) else { continue }
    if size == 512 {
        try? png.write(to: URL(fileURLWithPath: previewPNG))
    }
    let tagBytes = tag.data(using: .ascii)!
    var length = UInt32(8 + png.count).bigEndian
    body.append(tagBytes)
    withUnsafeBytes(of: &length) { body.append(contentsOf: $0) }
    body.append(png)
}

var icns = Data()
icns.append("icns".data(using: .ascii)!)
var totalLength = UInt32(8 + body.count).bigEndian
withUnsafeBytes(of: &totalLength) { icns.append(contentsOf: $0) }
icns.append(body)

try icns.write(to: URL(fileURLWithPath: outputICNS))
EOF

swiftc "$ICON_SRC" -o "$ICON_BIN"
"$ICON_BIN" "$RESOURCES_DIR/AppIcon.icns" "$PREVIEW_PNG"
rm -rf "$ICON_SRC" "$ICON_BIN"

codesign --force --deep --sign - "$APP_BUNDLE" >/dev/null 2>&1 || true

echo "Done! App bundle ready at: $APP_BUNDLE"
