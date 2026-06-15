import AppKit
import ScreenCaptureKit
import ColorDropCore

/// Reads the color of the pixel under the cursor using ScreenCaptureKit.
/// (The old CGWindowListCreateImage path is deprecated on macOS 14+ and returns
/// only the desktop layer without real Screen Recording permission.)
enum ColorSampler {

    static func hasScreenRecordingPermission() -> Bool {
        CGPreflightScreenCaptureAccess()
    }

    /// Registers the app in the Screen Recording list and triggers the prompt.
    @discardableResult
    static func requestPermission() -> Bool {
        CGRequestScreenCaptureAccess()
    }

    /// Samples the pixel under the cursor. `completion` is called on the main thread.
    static func sampleUnderCursor(_ completion: @escaping (PixelColor?) -> Void) {
        let mouse = NSEvent.mouseLocation   // global, points, bottom-left origin

        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) })
                ?? NSScreen.main,
              let displayID = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")]
                as? CGDirectDisplayID
        else { completion(nil); return }

        // Cursor position in this display's local, top-left-origin point space.
        let sourceRect = CGRect(
            x: mouse.x - screen.frame.minX,
            y: screen.frame.maxY - mouse.y,
            width: 1, height: 1
        )

        Task {
            let color = await capture(displayID: displayID, sourceRect: sourceRect)
            await MainActor.run { completion(color) }
        }
    }

    private static func capture(displayID: CGDirectDisplayID, sourceRect: CGRect) async -> PixelColor? {
        do {
            let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
            guard let display = content.displays.first(where: { $0.displayID == displayID }) else { return nil }

            let filter = SCContentFilter(display: display, excludingWindows: [])
            let config = SCStreamConfiguration()
            config.sourceRect = sourceRect
            config.width = 1
            config.height = 1
            config.showsCursor = false                 // don't sample the cursor itself
            config.colorSpaceName = CGColorSpace.sRGB

            let cgImage = try await SCScreenshotManager.captureImage(
                contentFilter: filter, configuration: config
            )
            return pixel(from: cgImage)
        } catch {
            return nil
        }
    }

    private static func pixel(from cgImage: CGImage) -> PixelColor? {
        var data = [UInt8](repeating: 0, count: 4)   // RGBA
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &data, width: 1, height: 1,
            bitsPerComponent: 8, bytesPerRow: 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        ctx.interpolationQuality = .none
        ctx.draw(cgImage, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return PixelColor(r: Int(data[0]), g: Int(data[1]), b: Int(data[2]))
    }
}
