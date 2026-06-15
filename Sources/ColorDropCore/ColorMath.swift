import Foundation

/// An 8-bit-per-channel RGB color and its string representations.
/// Pure logic, kept in its own module so it can be unit-tested without AppKit.
public struct PixelColor: Equatable {
    public let r: Int   // 0...255
    public let g: Int
    public let b: Int

    public init(r: Int, g: Int, b: Int) {
        self.r = r
        self.g = g
        self.b = b
    }

    public var hexString: String { String(format: "#%02X%02X%02X", r, g, b) }

    public var rgbString: String { "\(r), \(g), \(b)" }

    public var hslString: String {
        let (h, s, l) = hsl
        return "\(h)\u{00B0}, \(s)%, \(l)%"
    }

    /// Hue in degrees (0...359), saturation and lightness as integer percents.
    public var hsl: (h: Int, s: Int, l: Int) {
        let rf = Double(r) / 255, gf = Double(g) / 255, bf = Double(b) / 255
        let maxc = max(rf, gf, bf), minc = min(rf, gf, bf)
        let delta = maxc - minc
        let l = (maxc + minc) / 2
        var h = 0.0, s = 0.0
        if delta != 0 {
            s = l > 0.5 ? delta / (2 - maxc - minc) : delta / (maxc + minc)
            switch maxc {
            case rf: h = (gf - bf) / delta + (gf < bf ? 6 : 0)
            case gf: h = (bf - rf) / delta + 2
            default: h = (rf - gf) / delta + 4
            }
            h /= 6
        }
        let hue = (Int((h * 360).rounded()) % 360 + 360) % 360
        return (hue, Int((s * 100).rounded()), Int((l * 100).rounded()))
    }

    /// Relative luminance (0...1), used to pick readable overlay text on the swatch.
    public var luminance: Double {
        (0.299 * Double(r) + 0.587 * Double(g) + 0.114 * Double(b)) / 255
    }
}
