import UIKit

extension UIImage {
    /// The colour most worth tinting a wave with: the most vivid pixel, unless
    /// the cover is basically monochrome, in which case its average.
    func dominantHue() -> Double? {
        guard let source = cgImage else { return nil }

        let side = 28
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                data: &pixels,
                width: side,
                height: side,
                bitsPerComponent: 8,
                bytesPerRow: side * 4,
                space: space,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else { return nil }

        context.draw(source, in: CGRect(x: 0, y: 0, width: side, height: side))

        var bestScore = 0.0
        var bestHue = 0.0
        var red = 0.0
        var green = 0.0
        var blue = 0.0
        var count = 0.0

        for index in stride(from: 0, to: pixels.count, by: 4) {
            let r = Double(pixels[index]) / 255
            let g = Double(pixels[index + 1]) / 255
            let b = Double(pixels[index + 2]) / 255
            red += r
            green += g
            blue += b
            count += 1

            let hsb = UIColor(red: r, green: g, blue: b, alpha: 1).hsb
            let score = hsb.s * hsb.b
            if score > bestScore && hsb.b > 0.18 {
                bestScore = score
                bestHue = hsb.h
            }
        }

        guard count > 0 else { return nil }
        if bestScore > 0.14 {
            return bestHue
        }

        let average = UIColor(red: red / count, green: green / count, blue: blue / count, alpha: 1).hsb
        return average.s > 0.10 ? average.h : nil
    }
}

extension UIColor {
    var hsb: (h: Double, s: Double, b: Double) {
        var hue: CGFloat = 0
        var saturation: CGFloat = 0
        var brightness: CGFloat = 0
        var alpha: CGFloat = 0
        getHue(&hue, saturation: &saturation, brightness: &brightness, alpha: &alpha)
        return (Double(hue), Double(saturation), Double(brightness))
    }
}
