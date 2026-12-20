import AppKit
import FotoStempelCore
import SwiftUI
import UniformTypeIdentifiers

struct StampEditorCanvasView: View {
    @ObservedObject var viewModel: AppViewModel

    private enum ActiveDragTarget {
        case stamp
        case photo
    }

    @State private var activeDragTarget: ActiveDragTarget?
    @State private var dragStartOriginMM: CGPoint?
    @State private var snappedX = false
    @State private var snappedY = false
    @State private var pinchStartZoom: Double?
    @State private var isDropTargeted = false

    private let matLeft: CGFloat = 24
    private let matTop: CGFloat = 24

    var body: some View {
        ZStack {
            Color(NSColor(calibratedWhite: 0.14, alpha: 1.0))

            if let photo = viewModel.selectedPhoto {
                editorStage(for: photo)
            } else {
                emptyCanvasView
            }
        }
        .clipped()
        .onChange(of: viewModel.selectedPhotoID) { _ in
            viewModel.resetViewZoom()
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            handleDrop(providers: providers)
        }
        .overlay {
            if isDropTargeted {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                    .padding(12)
            }
        }
    }

    private var emptyCanvasView: some View {
        let l10n = viewModel.l10n
        return VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.accentColor.opacity(0.14))
                    .frame(width: 84, height: 84)
                Image(systemName: "seal.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(Color.accentColor)
            }

            VStack(spacing: 6) {
                Text(l10n.emptyCanvasTitle)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
                Text(l10n.emptyCanvasSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 380)
            }

            Button {
                viewModel.openPhotosPanel()
            } label: {
                Label(l10n.openPhotosEllipsis, systemImage: "photo.badge.plus")
                    .padding(.horizontal, 8)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(32)
    }

    @ViewBuilder
    private func editorStage(for photo: LoadedPhoto) -> some View {
        let config = photo.stampConfig
        let transform = photo.transform
        let l10n = viewModel.l10n

        GeometryReader { geo in
            let stampSizeMM = config.physicalSizeMM
            let basePxPerMM = WorldGeometry.pixelsPerMM(
                viewportSize: geo.size,
                imageSize: photo.pixelSize,
                stampSizeMM: stampSizeMM,
                transform: transform
            )
            let pxPerMM = basePxPerMM * viewModel.canvasViewZoom

            let originX: CGFloat = {
                if let focal = viewModel.canvasViewFocalMM {
                    return geo.size.width / 2.0 - focal.x * pxPerMM
                }
                return matLeft
            }()
            let originY: CGFloat = {
                if let focal = viewModel.canvasViewFocalMM {
                    return geo.size.height / 2.0 - focal.y * pxPerMM
                }
                return matTop
            }()

            let photoSizeMM = WorldGeometry.photoSizeMM(imageSize: photo.pixelSize, zoom: transform.photoZoom)
            let photoDisplayW = photoSizeMM.width * pxPerMM
            let photoDisplayH = photoSizeMM.height * pxPerMM
            let photoTopLeft = CGPoint(
                x: originX + CGFloat(transform.photoOriginXMM) * pxPerMM,
                y: originY + CGFloat(transform.photoOriginYMM) * pxPerMM
            )
            let photoCenter = CGPoint(
                x: photoTopLeft.x + photoDisplayW / 2.0,
                y: photoTopLeft.y + photoDisplayH / 2.0
            )

            let stampDisplayW = stampSizeMM.width * pxPerMM
            let stampDisplayH = stampSizeMM.height * pxPerMM
            let stampTopLeft = CGPoint(
                x: originX + CGFloat(transform.stampOriginXMM) * pxPerMM,
                y: originY + CGFloat(transform.stampOriginYMM) * pxPerMM
            )
            let stampRect = CGRect(
                x: stampTopLeft.x,
                y: stampTopLeft.y,
                width: stampDisplayW,
                height: stampDisplayH
            )
            let stampCenter = CGPoint(x: stampRect.midX, y: stampRect.midY)

            ZStack {
                // Checkerboard directly under the stamp area so transparent margins outside the photo are obvious
                CheckerboardView(
                    tileSize: 10,
                    lightColor: Color(white: 0.28),
                    darkColor: Color(white: 0.22)
                )
                .frame(width: stampDisplayW, height: stampDisplayH)
                .clipShape(StampSwiftUIShape(kind: config.shape, options: config.shapeOptions))
                .position(stampCenter)

                // Photo layer anchored at photoTopLeft (zooming grows right & down while keeping top-left pinned!)
                Image(nsImage: photo.previewNSImage)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: photoDisplayW, height: photoDisplayH)
                    .overlay {
                        if activeDragTarget == .photo {
                            Rectangle()
                                .stroke(Color.cyan.opacity(0.85), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                        }
                    }
                    .rotationEffect(.degrees(transform.photoRotationDegrees))
                    .position(photoCenter)

                // Dimmed surround with crisp transparent hole for the stamp shape
                InvertedStampMaskShape(
                    kind: config.shape,
                    options: config.shapeOptions,
                    holeRect: stampRect
                )
                .fill(Color.black.opacity(0.56), style: FillStyle(eoFill: true))
                .allowsHitTesting(false)

                // Snap-to-center guides while dragging either stamp or photo
                if let target = activeDragTarget {
                    let refCenter = (target == .stamp) ? photoCenter : stampCenter
                    if snappedX {
                        Path { p in
                            p.move(to: CGPoint(x: refCenter.x, y: 0))
                            p.addLine(to: CGPoint(x: refCenter.x, y: geo.size.height))
                        }
                        .stroke(Color.cyan.opacity(0.85), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .allowsHitTesting(false)
                    }
                    if snappedY {
                        Path { p in
                            p.move(to: CGPoint(x: 0, y: refCenter.y))
                            p.addLine(to: CGPoint(x: geo.size.width, y: refCenter.y))
                        }
                        .stroke(Color.cyan.opacity(0.85), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                        .allowsHitTesting(false)
                    }
                }

                // Crisp double-contrast outline around the stamp shape
                StampSwiftUIShape(kind: config.shape, options: config.shapeOptions)
                    .stroke(Color.black.opacity(0.65), lineWidth: 2.5)
                    .frame(width: stampDisplayW, height: stampDisplayH)
                    .position(stampCenter)
                    .allowsHitTesting(false)

                StampSwiftUIShape(kind: config.shape, options: config.shapeOptions)
                    .stroke(
                        activeDragTarget == .stamp ? Color.cyan : Color.white,
                        style: StrokeStyle(lineWidth: 1.5, dash: activeDragTarget == .stamp ? [] : [6, 4])
                    )
                    .frame(width: stampDisplayW, height: stampDisplayH)
                    .position(stampCenter)
                    .allowsHitTesting(false)

                // Subtle top-left anchor marker on the stamp bounding box
                Path { p in
                    let len: CGFloat = 10
                    p.move(to: CGPoint(x: stampRect.minX, y: stampRect.minY + len))
                    p.addLine(to: CGPoint(x: stampRect.minX, y: stampRect.minY))
                    p.addLine(to: CGPoint(x: stampRect.minX + len, y: stampRect.minY))
                }
                .stroke(Color.cyan.opacity(0.9), lineWidth: 2)
                .allowsHitTesting(false)

                // Subtle center crosshair inside stamp while dragging stamp
                if activeDragTarget == .stamp {
                    Path { p in
                        p.move(to: CGPoint(x: stampCenter.x - 8, y: stampCenter.y))
                        p.addLine(to: CGPoint(x: stampCenter.x + 8, y: stampCenter.y))
                        p.move(to: CGPoint(x: stampCenter.x, y: stampCenter.y - 8))
                        p.addLine(to: CGPoint(x: stampCenter.x, y: stampCenter.y + 8))
                    }
                    .stroke(Color.white.opacity(0.85), lineWidth: 1)
                    .allowsHitTesting(false)
                }

                // Dimension pill floating below stamp
                Text(dimensionBadgeText(for: config))
                    .font(.caption.monospacedDigit().weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(Color.black.opacity(0.72)))
                    .position(
                        x: max(60, min(geo.size.width - 60, stampCenter.x)),
                        y: min(geo.size.height - 62, max(44, stampRect.maxY + 18))
                    )
                    .allowsHitTesting(false)

                // Active drag indicator pill at top
                if let target = activeDragTarget {
                    Label(
                        target == .photo ? l10n.movingPhotoBadge : l10n.movingStampBadge,
                        systemImage: target == .photo ? "hand.draw" : "seal"
                    )
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.black.opacity(0.72)))
                    .position(x: geo.size.width / 2, y: 26)
                    .allowsHitTesting(false)
                }

                // Interaction layer: drag inside stamp -> move stamp; drag outside (or in Move Photo mode) -> move photo
                // Scroll zooms photo; ⌘+Scroll zooms the entire workspace view!
                ScrollWheelZoomCapture { delta, isCommand in
                    let factor = exp(Double(delta))
                    if isCommand {
                        viewModel.adjustViewZoom(byFactor: CGFloat(factor))
                    } else {
                        var t = viewModel.selectedPhotoTransform
                        t.photoZoom = max(0.15, min(8.0, t.photoZoom * factor))
                        viewModel.selectedPhotoTransform = t
                    }
                }
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 1)
                        .onChanged { value in
                            if activeDragTarget == nil {
                                let chosenTarget: ActiveDragTarget
                                if viewModel.canvasDragMode == .movePhoto {
                                    chosenTarget = .photo
                                } else {
                                    let hitPath = config.shape.cgPath(in: stampRect, options: config.shapeOptions)
                                    chosenTarget = hitPath.contains(value.startLocation) ? .stamp : .photo
                                }
                                activeDragTarget = chosenTarget
                                if chosenTarget == .stamp {
                                    dragStartOriginMM = CGPoint(
                                        x: viewModel.selectedPhotoTransform.stampOriginXMM,
                                        y: viewModel.selectedPhotoTransform.stampOriginYMM
                                    )
                                } else {
                                    dragStartOriginMM = CGPoint(
                                        x: viewModel.selectedPhotoTransform.photoOriginXMM,
                                        y: viewModel.selectedPhotoTransform.photoOriginYMM
                                    )
                                }
                            }

                            guard let target = activeDragTarget, let start = dragStartOriginMM else { return }
                            var nextX = Double(start.x) + Double(value.translation.width / pxPerMM)
                            var nextY = Double(start.y) + Double(value.translation.height / pxPerMM)
                            let snapThresholdMM = Double(7.0 / pxPerMM)

                            var t = viewModel.selectedPhotoTransform
                            let curPhotoSize = WorldGeometry.photoSizeMM(imageSize: photo.pixelSize, zoom: t.photoZoom)
                            if target == .stamp {
                                let targetCenterX = t.photoOriginXMM + Double(curPhotoSize.width) / 2.0
                                let targetCenterY = t.photoOriginYMM + Double(curPhotoSize.height) / 2.0
                                let candidateCenterX = nextX + Double(stampSizeMM.width) / 2.0
                                let candidateCenterY = nextY + Double(stampSizeMM.height) / 2.0

                                if abs(candidateCenterX - targetCenterX) < snapThresholdMM {
                                    nextX = targetCenterX - Double(stampSizeMM.width) / 2.0
                                    snappedX = true
                                } else {
                                    snappedX = false
                                }
                                if abs(candidateCenterY - targetCenterY) < snapThresholdMM {
                                    nextY = targetCenterY - Double(stampSizeMM.height) / 2.0
                                    snappedY = true
                                } else {
                                    snappedY = false
                                }
                                t.stampOriginXMM = nextX
                                t.stampOriginYMM = nextY
                            } else {
                                let targetCenterX = t.stampOriginXMM + Double(stampSizeMM.width) / 2.0
                                let targetCenterY = t.stampOriginYMM + Double(stampSizeMM.height) / 2.0
                                let candidateCenterX = nextX + Double(curPhotoSize.width) / 2.0
                                let candidateCenterY = nextY + Double(curPhotoSize.height) / 2.0

                                if abs(candidateCenterX - targetCenterX) < snapThresholdMM {
                                    nextX = targetCenterX - Double(curPhotoSize.width) / 2.0
                                    snappedX = true
                                } else {
                                    snappedX = false
                                }
                                if abs(candidateCenterY - targetCenterY) < snapThresholdMM {
                                    nextY = targetCenterY - Double(curPhotoSize.height) / 2.0
                                    snappedY = true
                                } else {
                                    snappedY = false
                                }
                                t.photoOriginXMM = nextX
                                t.photoOriginYMM = nextY
                            }
                            viewModel.selectedPhotoTransform = t
                        }
                        .onEnded { _ in
                            activeDragTarget = nil
                            dragStartOriginMM = nil
                            snappedX = false
                            snappedY = false
                        }
                )
                .simultaneousGesture(
                    MagnificationGesture()
                        .onChanged { scale in
                            if pinchStartZoom == nil {
                                pinchStartZoom = viewModel.selectedPhotoTransform.photoZoom
                            }
                            if let base = pinchStartZoom {
                                var t = viewModel.selectedPhotoTransform
                                t.photoZoom = max(0.15, min(8.0, base * Double(scale)))
                                viewModel.selectedPhotoTransform = t
                            }
                        }
                        .onEnded { _ in
                            pinchStartZoom = nil
                        }
                )
            }
            .overlay(alignment: .topTrailing) {
                viewZoomHUD
                    .padding(.top, 12)
                    .padding(.trailing, 12)
            }
            .overlay(alignment: .bottom) {
                floatingCanvasHUD
                    .padding(.bottom, 12)
            }
        }
    }

    private var viewZoomHUD: some View {
        let l10n = viewModel.l10n
        return HStack(spacing: 6) {
            Text(l10n.viewZoomLabel)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.65))

            Button {
                viewModel.zoomViewOut()
            } label: {
                Image(systemName: "minus.magnifyingglass")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)

            Text("\(Int((viewModel.canvasViewZoom * 100).rounded()))%")
                .font(.caption.monospacedDigit().weight(.medium))
                .foregroundStyle(.white)
                .frame(minWidth: 38)

            Button {
                viewModel.zoomViewIn()
            } label: {
                Image(systemName: "plus.magnifyingglass")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.white)

            if abs(viewModel.canvasViewZoom - 1.0) > 0.01 {
                Divider()
                    .frame(height: 12)
                    .overlay(Color.white.opacity(0.25))

                Button {
                    viewModel.focusViewOnStamp()
                } label: {
                    Image(systemName: "scope")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white)
                .help(l10n.centerBoth)

                Button(l10n.fitViewShort) {
                    viewModel.resetViewZoom()
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
                .tint(.white)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .environment(\.colorScheme, .dark)
        .shadow(color: .black.opacity(0.32), radius: 6, y: 2)
        .help(l10n.viewZoomTooltip)
    }

    private var floatingCanvasHUD: some View {
        let l10n = viewModel.l10n
        return HStack(spacing: 10) {
            Picker("", selection: $viewModel.canvasDragMode) {
                Label(l10n.dragModeStamp, systemImage: "seal").tag(CanvasDragMode.moveStamp)
                Label(l10n.dragModePhoto, systemImage: "hand.draw").tag(CanvasDragMode.movePhoto)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 196)
            .controlSize(.small)

            Text(viewModel.canvasDragMode == .moveStamp ? l10n.canvasHintStamp : l10n.canvasHintPhoto)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.78))
                .lineLimit(1)

            Divider()
                .frame(height: 14)
                .overlay(Color.white.opacity(0.25))

            Button {
                viewModel.addCurrentCutoutToTray()
            } label: {
                Label(l10n.addCutout, systemImage: "plus.circle.fill")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)

            Button {
                viewModel.saveCurrentCutoutAsPNG()
            } label: {
                Label(l10n.savePNG, systemImage: "square.and.arrow.down")
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .tint(.white)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(.ultraThinMaterial, in: Capsule())
        .environment(\.colorScheme, .dark)
        .shadow(color: .black.opacity(0.35), radius: 8, y: 3)
    }

    private func dimensionBadgeText(for config: StampConfiguration) -> String {
        switch config.unit {
        case .millimeters:
            return String(format: "%.0f × %.0f mm", config.widthValue, config.heightValue)
        case .centimeters:
            return String(format: "%.1f × %.1f cm", config.widthValue, config.heightValue)
        case .pixels:
            return String(format: "%.0f × %.0f px", config.widthValue, config.heightValue)
        }
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        let group = DispatchGroup()
        var urls: [URL] = []
        let lock = NSLock()

        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            group.enter()
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                defer { group.leave() }
                if let data = item as? Data,
                   let url = URL(dataRepresentation: data, relativeTo: nil) {
                    lock.lock()
                    urls.append(url)
                    lock.unlock()
                } else if let url = item as? URL {
                    lock.lock()
                    urls.append(url)
                    lock.unlock()
                }
            }
        }

        group.notify(queue: .main) {
            viewModel.loadPhotos(from: urls)
        }
        return !providers.isEmpty
    }
}
