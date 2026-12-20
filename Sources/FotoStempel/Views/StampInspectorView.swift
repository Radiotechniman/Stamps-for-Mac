import FotoStempelCore
import SwiftUI

struct StampInspectorView: View {
    @ObservedObject var viewModel: AppViewModel
    @State private var showSpecials = false

    private let shapeColumns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 4)

    private let dpiOptions: [Double] = [150, 300, 600]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                shapeSection
                Divider()
                sizeSection
                Divider()
                photoControlsSection
                Divider()
                livePreviewSection
            }
            .padding(14)
        }
        .background(Color(NSColor.windowBackgroundColor))
    }

    // MARK: - 1. Shape Picker

    private var shapeSection: some View {
        let l10n = viewModel.l10n
        let cfg = viewModel.stampConfig

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(l10n.stampShapeHeader, systemImage: "square.on.circle")
                    .font(.headline)
                Spacer()
                if viewModel.photos.count > 1 {
                    Button(l10n.applyToAllButton) {
                        viewModel.applyCurrentStampToAllPhotos()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .help(l10n.applyToAllTooltip)
                }
            }

            // Basic shapes (always visible, 2 neat rows of 4)
            LazyVGrid(columns: shapeColumns, spacing: 6) {
                ForEach(StampShapeKind.basicShapes) { kind in
                    shapeTile(kind: kind, cfg: cfg, l10n: l10n)
                }
            }

            // Expandable Specials section
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        showSpecials.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: showSpecials ? "chevron.down" : "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 10)
                        Image(systemName: "sparkles")
                            .font(.caption)
                            .foregroundStyle(Color.accentColor)
                        Text(l10n.specialsHeader(StampShapeKind.specialShapes.count))
                            .font(.caption.weight(.semibold))
                        Spacer()
                        if cfg.shape.isSpecial && !showSpecials {
                            Text(l10n.shapeName(cfg.shape))
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(Color.accentColor)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.accentColor.opacity(0.14)))
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 7)
                            .fill(Color.primary.opacity(0.05))
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if showSpecials {
                    LazyVGrid(columns: shapeColumns, spacing: 6) {
                        ForEach(StampShapeKind.specialShapes) { kind in
                            shapeTile(kind: kind, cfg: cfg, l10n: l10n)
                        }
                    }
                    .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }

            if cfg.shape.supportsCornerRadius {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(l10n.cornerRadius)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int(cfg.shapeOptions.cornerRadiusRatio * 100))%")
                            .font(.caption.monospacedDigit())
                    }
                    Slider(
                        value: Binding(
                            get: { viewModel.stampConfig.shapeOptions.cornerRadiusRatio },
                            set: { val in
                                var next = viewModel.stampConfig
                                next.shapeOptions.cornerRadiusRatio = val
                                viewModel.stampConfig = next
                            }
                        ),
                        in: 0.02...0.48
                    )
                }
            }

            if cfg.shape.supportsStarOptions {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(l10n.pointCount)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Stepper(
                            "\(cfg.shapeOptions.starPoints)",
                            value: Binding(
                                get: { viewModel.stampConfig.shapeOptions.starPoints },
                                set: { val in
                                    var next = viewModel.stampConfig
                                    next.shapeOptions.starPoints = val
                                    viewModel.stampConfig = next
                                }
                            ),
                            in: 4...12
                        )
                        .controlSize(.small)
                    }

                    HStack {
                        Text(l10n.pointDepth)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int((1.0 - cfg.shapeOptions.starInnerRatio) * 100))%")
                            .font(.caption.monospacedDigit())
                    }
                    Slider(
                        value: Binding(
                            get: { viewModel.stampConfig.shapeOptions.starInnerRatio },
                            set: { val in
                                var next = viewModel.stampConfig
                                next.shapeOptions.starInnerRatio = val
                                viewModel.stampConfig = next
                            }
                        ),
                        in: 0.25...0.72
                    )
                }
            }

            if cfg.shape.supportsScallopCount {
                HStack {
                    Text(l10n.scallopCount)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Stepper(
                        "\(cfg.shapeOptions.badgeScallops)",
                        value: Binding(
                            get: { viewModel.stampConfig.shapeOptions.badgeScallops },
                            set: { val in
                                var next = viewModel.stampConfig
                                next.shapeOptions.badgeScallops = val
                                viewModel.stampConfig = next
                            }
                        ),
                        in: 8...24
                    )
                    .controlSize(.small)
                }
            }

            if cfg.shape.supportsPostageNotches {
                HStack {
                    Text(l10n.postageNotches)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Stepper(
                        "\(cfg.shapeOptions.postageNotches)",
                        value: Binding(
                            get: { viewModel.stampConfig.shapeOptions.postageNotches },
                            set: { val in
                                var next = viewModel.stampConfig
                                next.shapeOptions.postageNotches = val
                                viewModel.stampConfig = next
                            }
                        ),
                        in: 3...12
                    )
                    .controlSize(.small)
                }
            }
        }
    }

    private func shapeTile(kind: StampShapeKind, cfg: StampConfiguration, l10n: L10n) -> some View {
        let isSelected = cfg.shape == kind
        let shapeTitle = l10n.shapeName(kind)
        return Button {
            var next = viewModel.stampConfig
            next.shape = kind
            viewModel.stampConfig = next
        } label: {
            VStack(spacing: 4) {
                StampSwiftUIShape(kind: kind, options: cfg.shapeOptions)
                    .fill(isSelected ? Color.accentColor : Color.primary.opacity(0.65))
                    .frame(width: 24, height: 24)
                Text(shapeTitle)
                    .font(.system(size: 9.5))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .padding(.horizontal, 2)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isSelected ? Color.accentColor : Color.primary.opacity(0.1), lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
        .help(shapeTitle)
    }

    // MARK: - 2. Size & Unit

    private var sizeSection: some View {
        let l10n = viewModel.l10n
        let cfg = viewModel.stampConfig

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(l10n.stampSizeHeader, systemImage: "ruler")
                    .font(.headline)
                Spacer()
                if viewModel.selectedPhoto != nil {
                    Text(l10n.perPhotoBadgeHint)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color.primary.opacity(0.07)))
                }
            }

            Picker("", selection: Binding(
                get: { viewModel.stampConfig.unit },
                set: { newUnit in
                    var next = viewModel.stampConfig
                    next.switchUnit(to: newUnit)
                    viewModel.stampConfig = next
                }
            )) {
                ForEach(StampUnit.allCases) { unit in
                    Text(unit.symbol).tag(unit)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(l10n.widthLabel(cfg.unit.symbol))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField(
                        "",
                        value: Binding(
                            get: { viewModel.stampConfig.widthValue },
                            set: { viewModel.updateWidth($0) }
                        ),
                        format: .number.precision(.fractionLength(0...2))
                    )
                    .textFieldStyle(.roundedBorder)
                }

                Button {
                    var next = viewModel.stampConfig
                    next.lockAspectRatio.toggle()
                    viewModel.stampConfig = next
                } label: {
                    Image(systemName: cfg.lockAspectRatio ? "link" : "link.badge.plus")
                        .foregroundStyle(cfg.lockAspectRatio ? Color.accentColor : .secondary)
                        .frame(width: 26, height: 26)
                }
                .buttonStyle(.bordered)
                .padding(.top, 16)
                .help(cfg.lockAspectRatio ? l10n.lockRatioLocked : l10n.lockRatioUnlocked)

                VStack(alignment: .leading, spacing: 3) {
                    Text(l10n.heightLabel(cfg.unit.symbol))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField(
                        "",
                        value: Binding(
                            get: { viewModel.stampConfig.heightValue },
                            set: { viewModel.updateHeight($0) }
                        ),
                        format: .number.precision(.fractionLength(0...2))
                    )
                    .textFieldStyle(.roundedBorder)
                }
            }

            HStack(spacing: 5) {
                presetButton("30 mm") { viewModel.applyPreset(width: 30, height: 30, unit: .millimeters) }
                presetButton("50 mm") { viewModel.applyPreset(width: 50, height: 50, unit: .millimeters) }
                presetButton("70 mm") { viewModel.applyPreset(width: 70, height: 70, unit: .millimeters) }
                presetButton("500 px") { viewModel.applyPreset(width: 500, height: 500, unit: .pixels) }
            }

            HStack {
                Text(l10n.printResolution)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Picker("DPI", selection: Binding(
                    get: { viewModel.stampConfig.dpi },
                    set: { val in
                        var next = viewModel.stampConfig
                        next.dpi = val
                        viewModel.stampConfig = next
                    }
                )) {
                    ForEach(dpiOptions, id: \.self) { dpi in
                        Text("\(Int(dpi)) DPI").tag(dpi)
                    }
                }
                .labelsHidden()
                .frame(width: 100)
                .controlSize(.small)
            }

            Text(cfg.formattedSummary)
                .font(.caption2.monospacedDigit())
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.primary.opacity(0.05))
                )
        }
    }

    private func presetButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .buttonStyle(.bordered)
            .controlSize(.mini)
    }

    // MARK: - 3. Photo Framing Controls

    private var photoControlsSection: some View {
        let isDisabled = viewModel.selectedPhoto == nil
        let l10n = viewModel.l10n

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(l10n.photoFramingHeader, systemImage: "crop.rotate")
                    .font(.headline)
                Spacer()
                Button(l10n.reset) {
                    viewModel.resetSelectedTransform()
                }
                .buttonStyle(.borderless)
                .font(.caption)
                .disabled(isDisabled)
            }

            HStack(spacing: 6) {
                Button(l10n.fitPhoto) {
                    viewModel.fitSelectedPhotoInsideStamp()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button(l10n.fillStamp) {
                    viewModel.fillSelectedStampWithPhoto()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Button(l10n.centerBoth) {
                    viewModel.centerSelectedStampAndPhoto()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .disabled(isDisabled)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(l10n.zoom)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int((viewModel.selectedPhotoTransform.photoZoom * 100).rounded()))%")
                        .font(.caption.monospacedDigit())
                }
                Slider(
                    value: Binding(
                        get: { viewModel.selectedPhotoTransform.photoZoom },
                        set: { val in
                            var t = viewModel.selectedPhotoTransform
                            t.photoZoom = val
                            viewModel.selectedPhotoTransform = t
                        }
                    ),
                    in: 0.15...6.0
                )
            }
            .disabled(isDisabled)

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(l10n.rotation)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int(viewModel.selectedPhotoTransform.photoRotationDegrees.rounded()))°")
                        .font(.caption.monospacedDigit())
                }
                Slider(
                    value: Binding(
                        get: { viewModel.selectedPhotoTransform.photoRotationDegrees },
                        set: { val in
                            var t = viewModel.selectedPhotoTransform
                            t.photoRotationDegrees = val
                            viewModel.selectedPhotoTransform = t
                        }
                    ),
                    in: -180...180
                )

                HStack(spacing: 6) {
                    Button("-90°") { viewModel.rotateSelectedPhoto(by: -90) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button("0°") {
                        var t = viewModel.selectedPhotoTransform
                        t.photoRotationDegrees = 0
                        viewModel.selectedPhotoTransform = t
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    Button("+90°") { viewModel.rotateSelectedPhoto(by: 90) }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Spacer()
                }
            }
            .disabled(isDisabled)
        }
    }

    // MARK: - 4. Live Transparent Cutout Preview

    private var livePreviewSection: some View {
        let l10n = viewModel.l10n
        return VStack(alignment: .leading, spacing: 8) {
            Label(l10n.livePreviewHeader, systemImage: "checkerboard.rectangle")
                .font(.headline)

            ZStack {
                CheckerboardView(tileSize: 8)
                if let previewImage = viewModel.makePreviewCutout(maxDimension: 260) {
                    Image(nsImage: previewImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .padding(10)
                } else {
                    Text(l10n.noPhotoSelected)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 150)
            .clipShape(RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.primary.opacity(0.15), lineWidth: 1)
            )
        }
    }
}
