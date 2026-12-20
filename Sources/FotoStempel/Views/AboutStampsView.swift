import AppKit
import SwiftUI

struct AboutStampsView: View {
    @ObservedObject var viewModel: AppViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let l10n = viewModel.l10n

        VStack(spacing: 16) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 96, height: 96)
                    .shadow(color: .black.opacity(0.22), radius: 8, y: 4)
            }

            VStack(spacing: 4) {
                Text("Stamps")
                    .font(.title.bold())
                Text(l10n.aboutVersion)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(l10n.aboutTagline)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 12)

            Divider()

            VStack(spacing: 6) {
                Text(l10n.aboutCredit)
                    .font(.subheadline.weight(.semibold))
                Text("© 2026 Radiotechniman")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                Text(l10n.menuLanguage)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Picker("", selection: $viewModel.language) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.displayName).tag(lang)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 170)
            }
            .padding(.top, 2)

            Button(l10n.closeButton) {
                dismiss()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
            .keyboardShortcut(.defaultAction)
            .padding(.top, 4)
        }
        .padding(24)
        .frame(width: 360)
    }
}
