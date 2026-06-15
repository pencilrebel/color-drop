import SwiftUI
import ColorDropCore

/// Drives the popover. Updated when a Shift+click captures a color.
final class ColorState: ObservableObject {
    @Published var color = PixelColor(r: 0, g: 0, b: 0)
    @Published var hasCaptured = false
    @Published var hasPermission = true
}
