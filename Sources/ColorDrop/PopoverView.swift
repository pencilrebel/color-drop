import SwiftUI
import ColorDropCore

struct PopoverView: View {
    @ObservedObject var state: ColorState
    var onGrantPermission: () -> Void = {}
    var onQuit: () -> Void = {}

    var body: some View {
        Group {
            if state.hasPermission {
                colorContent
            } else {
                permissionContent
            }
        }
        .frame(width: 240)
        .padding(12)
        // Suppress SwiftUI's implicit layout animation so the swatch doesn't
        // "fly in" from the corner the first time the popover appears.
        .transaction { $0.animation = nil }
    }

    // MARK: Color readout

    private var swatchColor: Color {
        Color(.sRGB,
              red: Double(state.color.r) / 255,
              green: Double(state.color.g) / 255,
              blue: Double(state.color.b) / 255)
    }

    private var colorContent: some View {
        VStack(spacing: 12) {
            // How-to sits above the preview, as the primary instruction.
            HStack(spacing: 6) {
                Image(systemName: "eyedropper")
                Text("\u{21E7} Shift-click anywhere to probe and copy the HEX colour.")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 8).fill(.primary.opacity(0.06)))

            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(state.hasCaptured ? swatchColor : Color(.windowBackgroundColor))
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(.primary.opacity(0.12))
                if state.hasCaptured {
                    Text(state.color.hexString)
                        .font(.system(.title3, design: .monospaced).weight(.semibold))
                        .foregroundStyle(state.color.luminance > 0.6 ? .black : .white)
                } else {
                    Text("No colour yet")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(height: 84)

            if state.hasCaptured {
                VStack(spacing: 2) {
                    CopyRow(label: "HEX", value: state.color.hexString)
                    CopyRow(label: "RGB", value: state.color.rgbString)
                    CopyRow(label: "HSL", value: state.color.hslString)
                }
                Text("Or click a value to copy just that format.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Permission prompt

    private var permissionContent: some View {
        VStack(spacing: 10) {
            Image(systemName: "lock.shield")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Screen Recording permission needed")
                .font(.headline)
                .multilineTextAlignment(.center)
            Text("Color Drop reads the pixel under your cursor. Enable Color Drop in Settings, then **quit and reopen** the app — macOS only applies the change on relaunch.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Open Screen Recording Settings\u{2026}", action: onGrantPermission)
                .buttonStyle(.borderedProminent)
            Button("Quit Color Drop", action: onQuit)
                .buttonStyle(.plain)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

/// A tappable row that copies its value to the clipboard with brief feedback.
private struct CopyRow: View {
    let label: String
    let value: String
    @State private var copied = false

    var body: some View {
        Button(action: copy) {
            HStack(spacing: 8) {
                Text(label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 32, alignment: .leading)
                Text(value)
                    .font(.system(.body, design: .monospaced))
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .font(.caption)
                    .foregroundStyle(copied ? Color.green : .secondary)
            }
            .padding(.vertical, 5)
            .padding(.horizontal, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(.primary.opacity(copied ? 0.06 : 0))
        )
    }

    private func copy() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(value, forType: .string)
        withAnimation { copied = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
            withAnimation { copied = false }
        }
    }
}
