import CoreGraphics
import Foundation
import ImageIO
import XCTest
@testable import FotoStempelCore

final class FotoStempelCoreTests: XCTestCase {

    private func makeSolidImage(width: Int, height: Int, r: CGFloat = 0.9, g: CGFloat = 0.2, b: CGFloat = 0.3) -> CGImage {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.setFillColor(CGColor(red: r, green: g, blue: b, alpha: 1.0))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return ctx.makeImage()!
    }

    private func rgbaAt(_ img: CGImage, x: Int, yFromTop: Int) -> (r: UInt8, g: UInt8, b: UInt8, a: UInt8) {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        var pixel: [UInt8] = [0, 0, 0, 0]
        let ctx = CGContext(
            data: &pixel,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.draw(img, in: CGRect(x: -x, y: -(img.height - 1 - yFromTop), width: img.width, height: img.height))
        return (pixel[0], pixel[1], pixel[2], pixel[3])
    }

    func testStampUnitConversion() {
        XCTAssertEqual(StampConfiguration.default.shape, .rectangle)
        var config = StampConfiguration(
            shape: .ellipse,
            unit: .millimeters,
            widthValue: 50.8,
            heightValue: 25.4,
            lockAspectRatio: false,
            dpi: 300.0
        )
        XCTAssertEqual(config.outputPixelSize.width, 600)
        XCTAssertEqual(config.outputPixelSize.height, 300)

        config.switchUnit(to: .centimeters)
        XCTAssertEqual(config.widthValue, 5.08, accuracy: 0.01)
        XCTAssertEqual(config.heightValue, 2.54, accuracy: 0.01)

        config.switchUnit(to: .pixels)
        XCTAssertEqual(config.widthValue, 600, accuracy: 1.0)
        XCTAssertEqual(config.heightValue, 300, accuracy: 1.0)
    }

    func testAllShapesProduceValidPaths() {
        let rect = CGRect(x: 0, y: 0, width: 200, height: 200)
        for kind in StampShapeKind.allCases {
            let path = kind.cgPath(in: rect, options: .default)
            XCTAssertFalse(path.isEmpty, "Shape \(kind) should produce a non-empty path")
            let bounds = path.boundingBoxOfPath
            XCTAssertGreaterThan(bounds.width, 150, "Shape \(kind) width should fill stamp")
            XCTAssertGreaterThan(bounds.height, 150, "Shape \(kind) height should fill stamp")
        }
    }

    func testCutoutTransparencyAndExactSizeAcrossDifferentPhotos() throws {
        let largePhoto = makeSolidImage(width: 2400, height: 1600)
        let smallPhoto = makeSolidImage(width: 600, height: 800)

        let config = StampConfiguration(
            shape: .ellipse,
            unit: .pixels,
            widthValue: 400,
            heightValue: 400,
            lockAspectRatio: true,
            dpi: 300
        )

        let t1 = WorldGeometry.initialTransform(imageSize: CGSize(width: 2400, height: 1600), stampSizeMM: config.physicalSizeMM)
        let t2 = WorldGeometry.initialTransform(imageSize: CGSize(width: 600, height: 800), stampSizeMM: config.physicalSizeMM)

        let cut1 = try XCTUnwrap(ImageProcessingService.renderCutout(
            sourceImage: largePhoto,
            config: config,
            transform: t1
        ))
        let cut2 = try XCTUnwrap(ImageProcessingService.renderCutout(
            sourceImage: smallPhoto,
            config: config,
            transform: t2
        ))

        XCTAssertEqual(cut1.width, 400)
        XCTAssertEqual(cut1.height, 400)
        XCTAssertEqual(cut2.width, 400)
        XCTAssertEqual(cut2.height, 400)

        XCTAssertEqual(rgbaAt(cut1, x: 2, yFromTop: 2).a, 0)
        XCTAssertEqual(rgbaAt(cut1, x: 397, yFromTop: 397).a, 0)
        XCTAssertEqual(rgbaAt(cut1, x: 200, yFromTop: 200).a, 255)

        let pngData = try ImageProcessingService.encodePNG(cgImage: cut1, dpi: 300)
        XCTAssertGreaterThan(pngData.count, 500)

        let source = try XCTUnwrap(CGImageSourceCreateWithData(pngData as CFData, nil))
        let props = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        let dpiW = props[kCGImagePropertyDPIWidth] as? Double ?? 0
        XCTAssertEqual(dpiW, 300, accuracy: 2.0)
    }

    func testMultiPagePrintLayoutAndPDFExport() {
        let img = makeSolidImage(width: 200, height: 200)
        let input = PrintCutoutInput(
            name: "Ster",
            cgImage: img,
            widthMM: 60,
            heightMM: 60,
            shape: .star,
            copies: 16
        )

        let settings = PrintSettings(
            paperSize: .a4,
            orientation: .portrait,
            marginMM: 10,
            spacingMM: 5,
            showCutLines: true,
            centerOnPage: true
        )

        let layout = PrintLayoutEngine.layout(items: [input], settings: settings)
        XCTAssertEqual(layout.totalItemsPlaced, 16)
        XCTAssertFalse(layout.hasOversizedItems)
        XCTAssertEqual(layout.pages.count, 2)
        XCTAssertEqual(layout.pages[0].placements.count, 12)
        XCTAssertEqual(layout.pages[1].placements.count, 4)

        XCTAssertEqual(layout.pages[0].placements[0].rectMM.width, 60, accuracy: 0.01)
        XCTAssertEqual(layout.pages[0].placements[0].rectMM.height, 60, accuracy: 0.01)

        let pdfData = PrintPDFRenderer.renderPDF(pages: layout.pages, settings: settings)
        XCTAssertNotNil(pdfData)
        if let pdfData, let provider = CGDataProvider(data: pdfData as CFData), let pdfDoc = CGPDFDocument(provider) {
            XCTAssertEqual(pdfDoc.numberOfPages, 2)
        } else {
            XCTFail("Generated PDF should be readable by CGPDFDocument")
        }
    }

    func testPhotoAndShapeOrientationAreUpright() throws {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil,
            width: 200,
            height: 200,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        // Bottom half = blue (y = 0..100 in Y-up), Top half = red (y = 100..200 in Y-up)
        ctx.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 200, height: 100))
        ctx.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 100, width: 200, height: 100))
        let biColorImage = try XCTUnwrap(ctx.makeImage())

        let config = StampConfiguration(
            shape: .triangle,
            unit: .millimeters,
            widthValue: 50,
            heightValue: 50,
            lockAspectRatio: true,
            dpi: 150
        )
        let t = WorldGeometry.initialTransform(imageSize: CGSize(width: 200, height: 200), stampSizeMM: config.physicalSizeMM)
        let cutout = try XCTUnwrap(ImageProcessingService.renderCutout(
            sourceImage: biColorImage,
            config: config,
            transform: t
        ))

        let w = cutout.width
        let h = cutout.height
        XCTAssertEqual(rgbaAt(cutout, x: 5, yFromTop: 5).a, 0)
        let bottomLeft = rgbaAt(cutout, x: 15, yFromTop: h - 10)
        XCTAssertEqual(bottomLeft.a, 255)
        XCTAssertGreaterThan(bottomLeft.b, 200)
        XCTAssertLessThan(bottomLeft.r, 50)
        let upperCenter = rgbaAt(cutout, x: w / 2, yFromTop: h / 5)
        XCTAssertEqual(upperCenter.a, 255)
        XCTAssertGreaterThan(upperCenter.r, 200)
        XCTAssertLessThan(upperCenter.b, 50)
    }

    func testPhotoPanAndStampMoveProduceIdenticalRelativeFraming() throws {
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil,
            width: 400,
            height: 400,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 200, width: 200, height: 200))
        ctx.setFillColor(CGColor(red: 0, green: 1, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 200, y: 200, width: 200, height: 200))
        ctx.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 200, height: 200))
        ctx.setFillColor(CGColor(red: 1, green: 1, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 200, y: 0, width: 200, height: 200))
        let quadImg = try XCTUnwrap(ctx.makeImage())

        let config = StampConfiguration(
            shape: .rectangle,
            unit: .millimeters,
            widthValue: 50,
            heightValue: 50,
            lockAspectRatio: true,
            dpi: 150
        )

        let moveStamp = PhotoTransform(
            stampOriginXMM: 55,
            stampOriginYMM: 35,
            photoOriginXMM: 20,
            photoOriginYMM: 20,
            photoZoom: 1.4,
            photoRotationDegrees: 18
        )
        let movePhotoOpposite = PhotoTransform(
            stampOriginXMM: 40,
            stampOriginYMM: 45,
            photoOriginXMM: 5,
            photoOriginYMM: 30,
            photoZoom: 1.4,
            photoRotationDegrees: 18
        )

        let imgA = try XCTUnwrap(ImageProcessingService.renderCutout(sourceImage: quadImg, config: config, transform: moveStamp))
        let imgB = try XCTUnwrap(ImageProcessingService.renderCutout(sourceImage: quadImg, config: config, transform: movePhotoOpposite))

        let dataA = try ImageProcessingService.encodePNG(cgImage: imgA, dpi: 150)
        let dataB = try ImageProcessingService.encodePNG(cgImage: imgB, dpi: 150)
        XCTAssertEqual(dataA, dataB)
    }

    func testResizingStampKeepsTopLeftAnchorAndPhotoStable() throws {
        // 400x400 image: top half red, bottom half blue
        let cs = CGColorSpace(name: CGColorSpace.sRGB)!
        let ctx = CGContext(
            data: nil,
            width: 400,
            height: 400,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: cs,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: 400, height: 200))
        ctx.setFillColor(CGColor(red: 1, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 200, width: 400, height: 200))
        let img = try XCTUnwrap(ctx.makeImage())

        // Photo sits at (20, 20) mm with size 100x100 mm (top half red: y=20..70, bottom half blue: y=70..120).
        // Stamp starts at (20, 20) mm.
        let transform = PhotoTransform(
            stampOriginXMM: 20,
            stampOriginYMM: 20,
            photoOriginXMM: 20,
            photoOriginYMM: 20,
            photoZoom: 1.0,
            photoRotationDegrees: 0
        )

        let config50x50 = StampConfiguration(
            shape: .rectangle,
            unit: .millimeters,
            widthValue: 50,
            heightValue: 50,
            lockAspectRatio: false,
            dpi: 150
        )
        let config50x100 = StampConfiguration(
            shape: .rectangle,
            unit: .millimeters,
            widthValue: 50,
            heightValue: 100,
            lockAspectRatio: false,
            dpi: 150
        )

        // Viewport scale stays 100% identical when resizing from 50x50 to 50x100!
        let vp = CGSize(width: 800, height: 700)
        let s1 = WorldGeometry.pixelsPerMM(viewportSize: vp, imageSize: CGSize(width: 400, height: 400), stampSizeMM: config50x50.physicalSizeMM, transform: transform)
        let s2 = WorldGeometry.pixelsPerMM(viewportSize: vp, imageSize: CGSize(width: 400, height: 400), stampSizeMM: config50x100.physicalSizeMM, transform: transform)
        XCTAssertEqual(s1, s2, accuracy: 0.0001)

        // Top 50x50 mm region of the 50x100 cutout is still pure RED (y=20..70), while bottom half reveals BLUE (y=70..120)!
        let cut50 = try XCTUnwrap(ImageProcessingService.renderCutout(sourceImage: img, config: config50x50, transform: transform))
        let cut100 = try XCTUnwrap(ImageProcessingService.renderCutout(sourceImage: img, config: config50x100, transform: transform))

        let top50 = rgbaAt(cut50, x: 10, yFromTop: 10)
        let top100 = rgbaAt(cut100, x: 10, yFromTop: 10)
        let bottom100 = rgbaAt(cut100, x: 10, yFromTop: cut100.height - 15)

        XCTAssertGreaterThan(top50.r, 200)
        XCTAssertGreaterThan(top100.r, 200)
        XCTAssertGreaterThan(bottom100.b, 200)
    }

    func testPostageStampPerforationsAndAll20ShapesRenderCleanly() throws {
        XCTAssertEqual(StampShapeKind.basicShapes.count, 8)
        XCTAssertEqual(StampShapeKind.specialShapes.count, 12)
        XCTAssertEqual(StampShapeKind.allCases.count, 20)

        let sourceImg = makeSolidImage(width: 400, height: 400, r: 0.2, g: 0.55, b: 0.9)
        let config = StampConfiguration(
            shape: .postageStamp,
            shapeOptions: StampShapeOptions(postageNotches: 6),
            unit: .pixels,
            widthValue: 240,
            heightValue: 240,
            lockAspectRatio: true,
            dpi: 300
        )
        let t = WorldGeometry.initialTransform(imageSize: CGSize(width: 400, height: 400), stampSizeMM: config.physicalSizeMM)
        let cutout = try XCTUnwrap(ImageProcessingService.renderCutout(sourceImage: sourceImg, config: config, transform: t))

        // Center of the postage stamp is opaque; center of a top-edge perforation notch is transparent!
        XCTAssertEqual(rgbaAt(cutout, x: 120, yFromTop: 120).a, 255)
        // First notch center on top edge for 6 notches across 240px is at x = 20px, y = 2px
        XCTAssertEqual(rgbaAt(cutout, x: 20, yFromTop: 2).a, 0)
        // Tooth between notches (x = 40px, y = 2px) is opaque!
        XCTAssertEqual(rgbaAt(cutout, x: 40, yFromTop: 2).a, 255)
    }
}
