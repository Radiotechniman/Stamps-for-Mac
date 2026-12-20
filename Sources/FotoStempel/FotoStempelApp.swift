import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct FotoStempelApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var viewModel = AppViewModel()

    var body: some Scene {
        WindowGroup("Stamps") {
            ContentView(viewModel: viewModel)
        }
        .defaultSize(width: 1260, height: 820)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button(viewModel.l10n.aboutStamps) {
                    viewModel.showAboutSheet = true
                }
            }

            CommandGroup(replacing: .newItem) {
                Button(viewModel.l10n.openPhotosEllipsis) {
                    viewModel.openPhotosPanel()
                }
                .keyboardShortcut("o", modifiers: .command)

                Divider()

                Button(viewModel.l10n.menuSaveCurrentPNG) {
                    viewModel.saveCurrentCutoutAsPNG()
                }
                .keyboardShortcut("s", modifiers: .command)
                .disabled(viewModel.selectedPhoto == nil)

                Button(viewModel.l10n.menuSaveAllPNG) {
                    viewModel.saveAllCutoutsToFolder()
                }
                .keyboardShortcut("s", modifiers: [.command, .shift])
                .disabled(viewModel.cutouts.isEmpty)

                Divider()

                Button(viewModel.l10n.printEllipsis) {
                    if viewModel.activeTab != .print {
                        viewModel.activeTab = .print
                    }
                    viewModel.openPrintDialog()
                }
                .keyboardShortcut("p", modifiers: .command)
                .disabled(viewModel.printLayout.pages.isEmpty)

                Button(viewModel.l10n.menuExportPDF) {
                    viewModel.exportPrintPDF()
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(viewModel.printLayout.pages.isEmpty)
            }

            CommandMenu(viewModel.l10n.menuView) {
                Button(viewModel.l10n.tabStamp) {
                    viewModel.activeTab = .stamp
                }
                .keyboardShortcut("1", modifiers: .command)

                Button(viewModel.l10n.tabPrint) {
                    viewModel.activeTab = .print
                }
                .keyboardShortcut("2", modifiers: .command)

                Divider()

                Button(viewModel.l10n.menuZoomInView) {
                    viewModel.zoomViewIn()
                }
                .keyboardShortcut("+", modifiers: .command)
                .disabled(viewModel.selectedPhoto == nil)

                Button(viewModel.l10n.menuZoomOutView) {
                    viewModel.zoomViewOut()
                }
                .keyboardShortcut("-", modifiers: .command)
                .disabled(viewModel.selectedPhoto == nil)

                Button(viewModel.l10n.menuResetViewZoom) {
                    viewModel.resetViewZoom()
                }
                .keyboardShortcut("0", modifiers: .command)
                .disabled(viewModel.selectedPhoto == nil)

                Divider()

                Picker(viewModel.l10n.menuLanguage, selection: $viewModel.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }
            }
        }
    }
}
