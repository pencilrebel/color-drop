import Foundation
import ColorDropCore

// Minimal assertion harness — no XCTest needed (this machine has only the
// Command Line Tools). Exits non-zero if anything fails.
var failures = 0
func check(_ actual: String, _ expected: String, _ name: String) {
    if actual == expected {
        print("  ok   \(name)")
    } else {
        failures += 1
        print("  FAIL \(name): expected \(expected), got \(actual)")
    }
}
func check(_ actual: Int, _ expected: Int, _ name: String) {
    check("\(actual)", "\(expected)", name)
}

print("ColorMath tests")

// HEX
check(PixelColor(r: 0, g: 0, b: 0).hexString, "#000000", "hex black")
check(PixelColor(r: 255, g: 255, b: 255).hexString, "#FFFFFF", "hex white")
check(PixelColor(r: 18, g: 52, b: 86).hexString, "#123456", "hex #123456")
check(PixelColor(r: 255, g: 0, b: 128).hexString, "#FF0080", "hex #FF0080")

// RGB
check(PixelColor(r: 12, g: 34, b: 56).rgbString, "12, 34, 56", "rgb string")

// HSL primaries / greys
check(PixelColor(r: 0, g: 0, b: 0).hsl.l, 0, "hsl black lightness")
check(PixelColor(r: 255, g: 255, b: 255).hsl.l, 100, "hsl white lightness")
check(PixelColor(r: 128, g: 128, b: 128).hsl.s, 0, "hsl grey saturation")
check(PixelColor(r: 255, g: 0, b: 0).hsl.h, 0, "hsl red hue")
check(PixelColor(r: 0, g: 255, b: 0).hsl.h, 120, "hsl green hue")
check(PixelColor(r: 0, g: 0, b: 255).hsl.h, 240, "hsl blue hue")

// HSL full example: #3498DB -> hsl(204, 70%, 53%)
let blue = PixelColor(r: 52, g: 152, b: 219).hsl
check(blue.h, 204, "hsl #3498DB hue")
check(blue.s, 70, "hsl #3498DB saturation")
check(blue.l, 53, "hsl #3498DB lightness")

// HSL string formatting (degree sign + percents)
check(PixelColor(r: 255, g: 0, b: 0).hslString, "0\u{00B0}, 100%, 50%", "hsl string format")

print(failures == 0 ? "\nAll tests passed." : "\n\(failures) test(s) FAILED.")
exit(failures == 0 ? 0 : 1)
