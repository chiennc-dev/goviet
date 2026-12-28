// Run with: swift Scripts/MakeIcon.swift /path/to/GoViet.iconset
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let space = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: Int, _ alpha: CGFloat = 1) -> CGColor {
    let rgb = [16, 8, 0].map { CGFloat((hex >> $0) & 255) / 255 }
    return CGColor(colorSpace: space, components: rgb + [alpha])!
}

func gradient(_ colors: CGColor...) -> CGGradient {
    CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil)!
}

// The tangent softens before reaching each straight edge. Coordinates start
// at the lower left of a 1024 pt canvas, with a 100 pt inset on each side.
func tile() -> CGPath {
    let path = CGMutablePath()
    let center = CGFloat(512)
    for i in 0..<4 {
        let rotation = CGAffineTransform(translationX: center, y: center)
            .rotated(by: CGFloat(i) * .pi / 2)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: x - center, y: y - center).applying(rotation)
        }
        if i == 0 { path.move(to: p(384, 100)) }
        path.addLine(to: p(640, 100))
        path.addCurve(to: p(871, 153), control1: p(791, 100), control2: p(822, 104))
        path.addCurve(to: p(924, 384), control1: p(920, 202), control2: p(924, 233))
    }
    path.closeSubpath()
    return path
}

func drawIcon(_ size: Int) -> CGImage {
    let scale = CGFloat(size) / 1024
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                        bytesPerRow: 0, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: scale, y: scale)
    let panel = tile()
    let small = size <= 32

    func fill(_ path: CGPath, _ paint: CGGradient, from: CGPoint, to: CGPoint,
              shadow: CGColor, drop: CGFloat, blur: CGFloat) {
        ctx.saveGState()
        // Shadows are measured in device pixels, independent of the transform.
        ctx.setShadow(offset: CGSize(width: 0, height: -drop * scale),
                      blur: blur * scale, color: shadow)
        ctx.addPath(path)
        ctx.setFillColor(shadow)
        ctx.drawPath(using: .eoFill)
        ctx.restoreGState()
        ctx.saveGState()
        ctx.addPath(path)
        ctx.clip(using: .evenOdd)
        ctx.drawLinearGradient(paint, start: from, end: to,
                               options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
        ctx.restoreGState()
    }

    fill(panel, gradient(color(0x358BFF), color(0x174BF3), color(0x2915AB)),
         from: CGPoint(x: 325, y: 924), to: CGPoint(x: 695, y: 100),
         shadow: color(0x0B1030, 0.56), drop: 14, blur: 27)
    ctx.saveGState()
    ctx.addPath(panel)
    ctx.clip()
    ctx.addPath(panel)
    ctx.setLineWidth(6)
    ctx.setStrokeColor(color(0xFFFFFF, 0.23))
    ctx.strokePath()
    ctx.restoreGState()

    // A broad lowercase bowl with thicker verticals and a taller counter.
    // At menu sizes leave extra room between the tilde and the bowl.
    let bowl = CGMutablePath()
    bowl.addEllipse(in: small ? CGRect(x: 280, y: 180, width: 464, height: 418)
                              : CGRect(x: 296, y: 202, width: 432, height: 416))
    bowl.addEllipse(in: small ? CGRect(x: 398, y: 280, width: 228, height: 218)
                              : CGRect(x: 403, y: 290, width: 218, height: 240))
    fill(bowl, gradient(color(0xFFFFFF), color(0xF5F9FF)),
         from: CGPoint(x: 512, y: 510), to: CGPoint(x: 512, y: 202),
         shadow: color(0x111158, 0.44), drop: 8, blur: 15)

    let wave = CGMutablePath()
    wave.move(to: CGPoint(x: 362, y: 716))
    wave.addCurve(to: CGPoint(x: 437, y: 762),
                  control1: CGPoint(x: 384, y: 746), control2: CGPoint(x: 405, y: 762))
    wave.addCurve(to: CGPoint(x: 587, y: 706),
                  control1: CGPoint(x: 491, y: 762), control2: CGPoint(x: 533, y: 706))
    wave.addCurve(to: CGPoint(x: 662, y: 752),
                  control1: CGPoint(x: 619, y: 706), control2: CGPoint(x: 640, y: 722))
    let tilde = wave.copy(strokingWithWidth: small ? 101 : 83, lineCap: .round,
                          lineJoin: .round, miterLimit: 1,
                          transform: CGAffineTransform(translationX: 0, y: small ? 15 : 0))
    fill(tilde, gradient(color(0xFFEA77), color(0xFFBA21)),
         from: CGPoint(x: 512, y: 810), to: CGPoint(x: 512, y: 670),
         shadow: color(0x160F6D, 0.50), drop: 8, blur: 14)
    return ctx.makeImage()!
}

guard CommandLine.arguments.count == 2 else {
    fatalError("Usage: swift MakeIcon.swift GoViet.iconset")
}
let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let suffix = scale == 2 ? "@2x" : ""
        let file = folder.appendingPathComponent("icon_\(points)x\(points)\(suffix).png")
        guard let destination = CGImageDestinationCreateWithURL(file as CFURL,
                                                              UTType.png.identifier as CFString,
                                                              1, nil) else {
            fatalError("Cannot write \(file.path)")
        }
        CGImageDestinationAddImage(destination, drawIcon(points * scale), nil)
        guard CGImageDestinationFinalize(destination) else { fatalError("Failed to save \(file.path)") }
    }
}
