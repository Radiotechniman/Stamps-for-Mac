import SwiftUI

struct ContentView: View {
    @ObservedObject var viewModel: AppViewModel

    var body: some View {
        let l10n = viewModel.l10n

        ZStack(alignment: .top) {
            Group {
                switch viewModel.activeTab {
                case .stamp:
                    stampWorkspace
                case .print:
                    PrintWorkspaceView(viewModel: viewModel)
                }
            }

            if let status = viewModel.statusMessage {
                Text(status)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(Color.black.opacity(0.82)))
                    .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
                    .padding(.top, 12)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .allowsHitTesting(false)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: viewModel.statusMessage)
        .toolbar {
            ToolbarItem(placement: .navigation) {
                Button {
                    viewModel.openPhotosPanel()
                } label: {
                    Label(l10n.openPhotos, systemImage: "photo.badge.plus")
                }
                .help(l10n.openPhotosTooltip)
            }

            ToolbarItem(placement: .principal) {
                Picker("", selection: $viewModel.activeTab) {
                    Label(l10n.tabStamp, systemImage: AppTab.stamp.systemImage)
                        .tag(AppTab.stamp)
                    Label(l10n.tabPrint, systemImage: AppTab.print.systemImage)
                        .tag(AppTab.print)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 280)
            }

            ToolbarItemGroup(placement: .primaryAction) {
                if viewModel.activeTab == .stamp {
                    Button {
                        viewModel.addCurrentCutoutToTray()
                    } label: {
                        Label(l10n.addCutout, systemImage: "plus.circle")
                    }
                    .disabled(viewModel.selectedPhoto == nil)
                    .help(l10n.addCutoutTooltip)

                    Button {
                        viewModel.saveCurrentCutoutAsPNG()
                    } label: {
                        Label(l10n.savePNG, systemImage: "square.and.arrow.down")
                    }
                    .disabled(viewModel.selectedPhoto == nil)
                    .help(l10n.savePNGTooltip)
                } else {
                    Button {
                        viewModel.exportPrintPDF()
                    } label: {
                        Label("PDF", systemImage: "doc.richtext")
                    }
                    .disabled(viewModel.printLayout.pages.isEmpty)

                    Button {
                        viewModel.openPrintDialog()
                    } label: {
                        Label(l10n.printButton, systemImage: "printer")
                    }
                    .disabled(viewModel.printLayout.pages.isEmpty)
                    .help(l10n.printTooltip)
                }

                Button {
                    viewModel.showAboutSheet = true
                } label: {
                    Image(systemName: "info.circle")
                }
                .help(l10n.aboutStamps)
            }
        }
        .sheet(isPresented: $viewModel.showAboutSheet) {
            AboutStampsView(viewModel: viewModel)
        }
        .alert(
            l10n.alertTitle,
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button(l10n.ok, role: .cancel) {
                viewModel.errorMessage = nil
            }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .frame(minWidth: 1020, minHeight: 680)
    }

    private var stampWorkspace: some View {
        HSplitView {
            PhotoSidebarView(viewModel: viewModel)
                .frame(minWidth: 195, idealWidth: 225, maxWidth: 280)

            VStack(spacing: 0) {
                StampEditorCanvasView(viewModel: viewModel)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                CutoutTrayView(viewModel: viewModel)
            }
            .frame(minWidth: 460, maxWidth: .infinity, maxHeight: .infinity)

            StampInspectorView(viewModel: viewModel)
                .frame(minWidth: 270, idealWidth: 295, maxWidth: 340)
        }
    }
}
