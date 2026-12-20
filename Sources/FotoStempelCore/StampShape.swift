import CoreGraphics
import Foundation

public enum StampShapeKind: String, CaseIterable, Identifiable, Codable, Sendable {
    // Basic shapes (always visible)
    case rectangle
    case roundedRectangle
    case ellipse
    case triangle
    case star
    case heart
    case hexagon
    case diamond

    // Special shapes (inside expandable Specials section)
    case postageStamp
    case ticket
    case arch
    case scallopedBadge
    case cloud
    case clover
    case shield
    case speechBubble
    case tag
    case teardrop
    case banner
    case octagon

    public var id: String { rawValue }

    public static let basicShapes: [StampShapeKind] = [
        .rectangle,
        .roundedRectangle,
        .ellipse,
        .triangle,
        .star,
        .heart,
        .hexagon,
        .diamond
    ]

    public static let specialShapes: [StampShapeKind] = [
        .postageStamp,
        .ticket,
        .arch,
        .scallopedBadge,
        .cloud,
        .clover,
        .shield,
        .speechBubble,
        .tag,
        .teardrop,
        .banner,
        .octagon
    ]

    public var isSpecial: Bool {
        Self.specialShapes.contains(self)
    }

    public var displayName: String {
        switch self {
        case .rectangle: return "Square"
        case .roundedRectangle: return "Rounded"
        case .ellipse: return "Circle / Oval"
        case .triangle: return "Triangle"
        case .star: return "Star"
        case .heart: return "Heart"
        case .hexagon: return "Hexagon"
        case .diamond: return "Diamond"
        case .postageStamp: return "Postage Stamp"
        case .ticket: return "Ticket"
        case .arch: return "Arch"
        case .scallopedBadge: return "Seal"
        case .cloud: return "Cloud"
        case .clover: return "Clover"
        case .shield: return "Shield"
        case .speechBubble: return "Bubble"
        case .tag: return "Tag"
        case .teardrop: return "Teardrop"
        case .banner: return "Banner"
        case .octagon: return "Octagon"
        }
    }

    public var supportsCornerRadius: Bool {
        self == .roundedRectangle
    }

    public var supportsStarOptions: Bool {
        self == .star
    }

    public var supportsScallopCount: Bool {
        self == .scallopedBadge
    }

    public var supportsPostageNotches: Bool {
        self == .postageStamp
    }

    /// Generates a closed CGPath in a top-left Y-down coordinate system (matching SwiftUI Path).
    public func cgPath(in rect: CGRect, options: StampShapeOptions = .default) -> CGPath {
        guard rect.width > 0, rect.height > 0 else {
            return CGMutablePath()
        }

        switch self {
        case .rectangle:
            return CGPath(rect: rect, transform: nil)

        case .roundedRectangle:
            let minSide = min(rect.width, rect.height)
            let radius = min(max(options.cornerRadiusRatio, 0.0), 0.5) * minSide
            return CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)

        case .ellipse:
            return CGPath(ellipseIn: rect, transform: nil)

        case .triangle:
            let path = CGMutablePath()
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.closeSubpath()
            return path

        case .star:
            return makeStarPath(
                in: rect,
                points: max(3, min(16, options.starPoints)),
                innerRatio: max(0.2, min(0.85, options.starInnerRatio))
            )

        case .heart:
            return makeHeartPath(in: rect)

        case .hexagon:
            return makeRegularPolygonPath(in: rect, sides: 6, angleOffset: -.pi / 2)

        case .octagon:
            return makeRegularPolygonPath(in: rect, sides: 8, angleOffset: -.pi / 2 + .pi / 8)

        case .diamond:
            let path = CGMutablePath()
            path.move(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
            path.closeSubpath()
            return path

        case .scallopedBadge:
            return makeScallopedBadgePath(in: rect, lobes: max(6, min(28, options.badgeScallops)))

        case .postageStamp:
            return makePostageStampPath(in: rect, shortSideNotches: max(3, min(14, options.postageNotches)))

        case .ticket:
            return makeTicketPath(in: rect)

        case .arch:
            return makeArchPath(in: rect)

        case .cloud:
            return makeCloudPath(in: rect)

        case .clover:
            return makeCloverPath(in: rect)

        case .shield:
            return makeShieldPath(in: rect)

        case .speechBubble:
            return makeSpeechBubblePath(in: rect)

        case .tag:
            return makeTagPath(in: rect)

        case .teardrop:
            return makeTeardropPath(in: rect)

        case .banner:
            return makeBannerPath(in: rect)
        }
    }

    // MARK: - Basic Shape Builders

    private func makeRegularPolygonPath(in rect: CGRect, sides: Int, angleOffset: CGFloat) -> CGPath {
        var points: [CGPoint] = []
        points.reserveCapacity(sides)
        for i in 0..<sides {
            let angle = angleOffset + CGFloat(i) * (2.0 * .pi / CGFloat(sides))
            points.append(CGPoint(x: cos(angle), y: sin(angle)))
        }
        return fittedPolygonPath(unitPoints: points, in: rect)
    }

    private func makeStarPath(in rect: CGRect, points count: Int, innerRatio: CGFloat) -> CGPath {
        var vertices: [CGPoint] = []
        vertices.reserveCapacity(count * 2)
        let angleStep = .pi / CGFloat(count)
        let startAngle: CGFloat = -.pi / 2

        for i in 0..<(count * 2) {
            let radius: CGFloat = (i % 2 == 0) ? 1.0 : innerRatio
            let angle = startAngle + CGFloat(i) * angleStep
            vertices.append(CGPoint(x: cos(angle) * radius, y: sin(angle) * radius))
        }
        return fittedPolygonPath(unitPoints: vertices, in: rect)
    }

    /// Fits arbitrary unit-space polygon vertices cleanly into `rect` so the shape fills the full stamp bounds.
    private func fittedPolygonPath(unitPoints: [CGPoint], in rect: CGRect) -> CGPath {
        guard let first = unitPoints.first else { return CGMutablePath() }
        var minX = first.x, maxX = first.x
        var minY = first.y, maxY = first.y
        for p in unitPoints {
            minX = min(minX, p.x)
            maxX = max(maxX, p.x)
            minY = min(minY, p.y)
            maxY = max(maxY, p.y)
        }
        let spanX = max(maxX - minX, 0.0001)
        let spanY = max(maxY - minY, 0.0001)

        let path = CGMutablePath()
        for (index, p) in unitPoints.enumerated() {
            let x = rect.minX + ((p.x - minX) / spanX) * rect.width
            let y = rect.minY + ((p.y - minY) / spanY) * rect.height
            let pt = CGPoint(x: x, y: y)
            if index == 0 {
                path.move(to: pt)
            } else {
                path.addLine(to: pt)
            }
        }
        path.closeSubpath()
        return path
    }

    private func makeHeartPath(in rect: CGRect) -> CGPath {
        let sampleCount = 160
        var unitPoints: [CGPoint] = []
        unitPoints.reserveCapacity(sampleCount)

        for i in 0..<sampleCount {
            let t = CGFloat(i) / CGFloat(sampleCount) * 2.0 * .pi
            let x = 16.0 * pow(sin(t), 3)
            let y = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
            unitPoints.append(CGPoint(x: x, y: y))
        }
        return fittedPolygonPath(unitPoints: unitPoints, in: rect)
    }

    private func makeScallopedBadgePath(in rect: CGRect, lobes: Int) -> CGPath {
        let sampleCount = lobes * 16
        var unitPoints: [CGPoint] = []
        unitPoints.reserveCapacity(sampleCount)
        let amplitude: CGFloat = 0.075

        for i in 0..<sampleCount {
            let theta = CGFloat(i) / CGFloat(sampleCount) * 2.0 * .pi
            let r = 1.0 - amplitude + amplitude * abs(cos(CGFloat(lobes) * theta / 2.0))
            unitPoints.append(CGPoint(x: cos(theta) * r, y: sin(theta) * r))
        }
        return fittedPolygonPath(unitPoints: unitPoints, in: rect)
    }

    // MARK: - Special Shape Builders (Y-down coordinate space)

    /// Perforated postage stamp contour with proportional evenly spaced semicircular cutouts on all 4 sides.
    private func makePostageStampPath(in rect: CGRect, shortSideNotches: Int) -> CGPath {
        let minSide = min(rect.width, rect.height)
        let pitch = minSide / CGFloat(shortSideNotches)
        let notchesX = max(3, min(32, Int((rect.width / pitch).rounded())))
        let notchesY = max(3, min(32, Int((rect.height / pitch).rounded())))

        let stepX = rect.width / CGFloat(notchesX)
        let stepY = rect.height / CGFloat(notchesY)
        let notchRadius = min(stepX, stepY) * 0.27

        let path = CGMutablePath()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))

        // Top edge (left -> right): inward notches dip downward (+Y, angle pi -> pi/2 -> 0)
        for i in 0..<notchesX {
            let cx = rect.minX + (CGFloat(i) + 0.5) * stepX
            path.addLine(to: CGPoint(x: cx - notchRadius, y: rect.minY))
            path.addArc(
                center: CGPoint(x: cx, y: rect.minY),
                radius: notchRadius,
                startAngle: .pi,
                endAngle: 0,
                clockwise: true
            )
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))

        // Right edge (top -> bottom): inward notches dip leftward (-X, angle -pi/2 -> pi -> pi/2)
        for j in 0..<notchesY {
            let cy = rect.minY + (CGFloat(j) + 0.5) * stepY
            path.addLine(to: CGPoint(x: rect.maxX, y: cy - notchRadius))
            path.addArc(
                center: CGPoint(x: rect.maxX, y: cy),
                radius: notchRadius,
                startAngle: -.pi / 2,
                endAngle: .pi / 2,
                clockwise: true
            )
        }
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))

        // Bottom edge (right -> left): inward notches dip upward (-Y, angle 0 -> -pi/2 -> -pi)
        for i in stride(from: notchesX - 1, through: 0, by: -1) {
            let cx = rect.minX + (CGFloat(i) + 0.5) * stepX
            path.addLine(to: CGPoint(x: cx + notchRadius, y: rect.maxY))
            path.addArc(
                center: CGPoint(x: cx, y: rect.maxY),
                radius: notchRadius,
                startAngle: 0,
                endAngle: .pi,
                clockwise: true
            )
        }
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))

        // Left edge (bottom -> top): inward notches dip rightward (+X, angle pi/2 -> 0 -> -pi/2)
        for j in stride(from: notchesY - 1, through: 0, by: -1) {
            let cy = rect.minY + (CGFloat(j) + 0.5) * stepY
            path.addLine(to: CGPoint(x: rect.minX, y: cy + notchRadius))
            path.addArc(
                center: CGPoint(x: rect.minX, y: cy),
                radius: notchRadius,
                startAngle: .pi / 2,
                endAngle: -.pi / 2,
                clockwise: true
            )
        }

        path.closeSubpath()
        return path
    }

    /// Vintage ticket with concave quarter-circle notches at all four corners.
    private func makeTicketPath(in rect: CGRect) -> CGPath {
        let r = min(rect.width, rect.height) * 0.16
        let path = CGMutablePath()

        path.move(to: CGPoint(x: rect.minX + r, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - r, y: rect.minY))
        path.addArc(center: CGPoint(x: rect.maxX, y: rect.minY), radius: r, startAngle: .pi, endAngle: .pi / 2, clockwise: true)

        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - r))
        path.addArc(center: CGPoint(x: rect.maxX, y: rect.maxY), radius: r, startAngle: -.pi / 2, endAngle: .pi, clockwise: true)

        path.addLine(to: CGPoint(x: rect.minX + r, y: rect.maxY))
        path.addArc(center: CGPoint(x: rect.minX, y: rect.maxY), radius: r, startAngle: 0, endAngle: -.pi / 2, clockwise: true)

        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + r))
        path.addArc(center: CGPoint(x: rect.minX, y: rect.minY), radius: r, startAngle: .pi / 2, endAngle: 0, clockwise: true)

        path.closeSubpath()
        return path
    }

    /// Classic dome photo arch (smooth elliptical arch top, crisp flat bottom).
    private func makeArchPath(in rect: CGRect) -> CGPath {
        let archHeight = min(rect.width * 0.5, rect.height * 0.6)
        let shoulderY = rect.minY + archHeight
        let rx = rect.width / 2.0
        let ry = archHeight
        let k: CGFloat = 0.5522847498

        let path = CGMutablePath()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: shoulderY))
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control1: CGPoint(x: rect.minX, y: shoulderY - ry * k),
            control2: CGPoint(x: rect.midX - rx * k, y: rect.minY)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: shoulderY),
            control1: CGPoint(x: rect.midX + rx * k, y: rect.minY),
            control2: CGPoint(x: rect.maxX, y: shoulderY - ry * k)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }

    /// Smooth fluffy cloud silhouette normalized cleanly to `rect`.
    private func makeCloudPath(in rect: CGRect) -> CGPath {
        let w = rect.width
        let h = rect.height
        let x0 = rect.minX
        let y0 = rect.minY

        func pt(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
            CGPoint(x: x0 + u * w, y: y0 + v * h)
        }

        let path = CGMutablePath()
        // Flat-ish puffy base from left to right
        path.move(to: pt(0.22, 0.86))
        // Left lobe curving up
        path.addCurve(to: pt(0.14, 0.45), control1: pt(0.01, 0.86), control2: pt(-0.02, 0.50))
        // Top-left hump
        path.addCurve(to: pt(0.36, 0.25), control1: pt(0.12, 0.26), control2: pt(0.26, 0.18))
        // Tall center hump
        path.addCurve(to: pt(0.68, 0.26), control1: pt(0.42, 0.04), control2: pt(0.64, 0.04))
        // Top-right hump
        path.addCurve(to: pt(0.87, 0.48), control1: pt(0.80, 0.22), control2: pt(0.90, 0.34))
        // Right lobe curving down to base
        path.addCurve(to: pt(0.78, 0.86), control1: pt(1.02, 0.54), control2: pt(0.98, 0.86))
        // Gentle bottom curve
        path.addCurve(to: pt(0.22, 0.86), control1: pt(0.62, 0.90), control2: pt(0.38, 0.90))
        path.closeSubpath()
        return path
    }

    /// Lush four-leaf clover / quatrefoil blossom with generous interior area for photos.
    private func makeCloverPath(in rect: CGRect) -> CGPath {
        let sampleCount = 200
        var unitPoints: [CGPoint] = []
        unitPoints.reserveCapacity(sampleCount)

        for i in 0..<sampleCount {
            let theta = CGFloat(i) / CGFloat(sampleCount) * 2.0 * .pi
            // Four plump rounded petals oriented diagonally like a classic 4-leaf clover
            let lobe = pow(abs(sin(2.0 * theta)), 0.62)
            let r = 0.48 + 0.52 * lobe
            unitPoints.append(CGPoint(x: cos(theta) * r, y: sin(theta) * r))
        }
        return fittedPolygonPath(unitPoints: unitPoints, in: rect)
    }

    /// Classic heraldic shield / crest shape.
    private func makeShieldPath(in rect: CGRect) -> CGPath {
        let w = rect.width
        let h = rect.height
        let x0 = rect.minX
        let y0 = rect.minY

        func pt(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
            CGPoint(x: x0 + u * w, y: y0 + v * h)
        }

        let path = CGMutablePath()
        path.move(to: pt(0.50, 0.0))
        path.addCurve(to: pt(0.96, 0.10), control1: pt(0.68, 0.08), control2: pt(0.84, 0.10))
        path.addLine(to: pt(0.96, 0.46))
        path.addCurve(to: pt(0.50, 1.00), control1: pt(0.96, 0.74), control2: pt(0.72, 0.90))
        path.addCurve(to: pt(0.04, 0.46), control1: pt(0.28, 0.90), control2: pt(0.04, 0.74))
        path.addLine(to: pt(0.04, 0.10))
        path.addCurve(to: pt(0.50, 0.0), control1: pt(0.16, 0.10), control2: pt(0.32, 0.08))
        path.closeSubpath()
        return path
    }

    /// Rounded comic / photo speech bubble with bottom-left pointer tail.
    private func makeSpeechBubblePath(in rect: CGRect) -> CGPath {
        let bodyH = rect.height * 0.80
        let bodyRect = CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: bodyH)
        let r = min(bodyRect.width, bodyRect.height) * 0.24

        let tailStartX = rect.minX + rect.width * 0.36
        let tailEndX = rect.minX + rect.width * 0.20
        let tailTip = CGPoint(x: rect.minX + rect.width * 0.14, y: rect.maxY)

        let path = CGMutablePath()
        path.move(to: CGPoint(x: bodyRect.minX + r, y: bodyRect.minY))
        path.addLine(to: CGPoint(x: bodyRect.maxX - r, y: bodyRect.minY))
        path.addQuadCurve(to: CGPoint(x: bodyRect.maxX, y: bodyRect.minY + r), control: CGPoint(x: bodyRect.maxX, y: bodyRect.minY))
        path.addLine(to: CGPoint(x: bodyRect.maxX, y: bodyRect.maxY - r))
        path.addQuadCurve(to: CGPoint(x: bodyRect.maxX - r, y: bodyRect.maxY), control: CGPoint(x: bodyRect.maxX, y: bodyRect.maxY))

        // Bottom edge with tail
        path.addLine(to: CGPoint(x: tailStartX, y: bodyRect.maxY))
        path.addLine(to: tailTip)
        path.addLine(to: CGPoint(x: tailEndX, y: bodyRect.maxY))

        path.addLine(to: CGPoint(x: bodyRect.minX + r, y: bodyRect.maxY))
        path.addQuadCurve(to: CGPoint(x: bodyRect.minX, y: bodyRect.maxY - r), control: CGPoint(x: bodyRect.minX, y: bodyRect.maxY))
        path.addLine(to: CGPoint(x: bodyRect.minX, y: bodyRect.minY + r))
        path.addQuadCurve(to: CGPoint(x: bodyRect.minX + r, y: bodyRect.minY), control: CGPoint(x: bodyRect.minX, y: bodyRect.minY))
        path.closeSubpath()
        return path
    }

    /// Classic chamfered gift / luggage tag.
    private func makeTagPath(in rect: CGRect) -> CGPath {
        let shoulderH = min(rect.height * 0.26, rect.width * 0.34)
        let shoulderInset = rect.width * 0.24
        let cornerR = min(rect.width, rect.height) * 0.08

        let path = CGMutablePath()
        path.move(to: CGPoint(x: rect.minX + shoulderInset, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX - shoulderInset, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + shoulderH))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - cornerR))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - cornerR, y: rect.maxY), control: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + cornerR, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - cornerR), control: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + shoulderH))
        path.closeSubpath()
        return path
    }

    /// Graceful pointed-top teardrop.
    private func makeTeardropPath(in rect: CGRect) -> CGPath {
        let w = rect.width
        let h = rect.height
        let x0 = rect.minX
        let y0 = rect.minY

        func pt(_ u: CGFloat, _ v: CGFloat) -> CGPoint {
            CGPoint(x: x0 + u * w, y: y0 + v * h)
        }

        let path = CGMutablePath()
        path.move(to: pt(0.50, 0.0))
        path.addCurve(to: pt(0.98, 0.64), control1: pt(0.68, 0.22), control2: pt(0.98, 0.42))
        path.addCurve(to: pt(0.50, 1.00), control1: pt(0.98, 0.86), control2: pt(0.78, 1.00))
        path.addCurve(to: pt(0.02, 0.64), control1: pt(0.22, 1.00), control2: pt(0.02, 0.86))
        path.addCurve(to: pt(0.50, 0.0), control1: pt(0.02, 0.42), control2: pt(0.32, 0.22))
        path.closeSubpath()
        return path
    }

    /// Classic swallowtail pennant / banner.
    private func makeBannerPath(in rect: CGRect) -> CGPath {
        let notchDepth = min(rect.height * 0.22, rect.width * 0.36)
        let path = CGMutablePath()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY - notchDepth))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

public struct StampShapeOptions: Equatable, Codable, Sendable {
    public var cornerRadiusRatio: CGFloat
    public var starPoints: Int
    public var starInnerRatio: CGFloat
    public var badgeScallops: Int
    public var postageNotches: Int

    public static let `default` = StampShapeOptions(
        cornerRadiusRatio: 0.18,
        starPoints: 5,
        starInnerRatio: 0.45,
        badgeScallops: 14,
        postageNotches: 6
    )

    public init(
        cornerRadiusRatio: CGFloat = 0.18,
        starPoints: Int = 5,
        starInnerRatio: CGFloat = 0.45,
        badgeScallops: Int = 14,
        postageNotches: Int = 6
    ) {
        self.cornerRadiusRatio = cornerRadiusRatio
        self.starPoints = starPoints
        self.starInnerRatio = starInnerRatio
        self.badgeScallops = badgeScallops
        self.postageNotches = postageNotches
    }
}
