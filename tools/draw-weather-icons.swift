import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let size = 56
let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)

func color(_ rgb: UInt32) -> CGColor {
    CGColor(red: CGFloat((rgb >> 16) & 255) / 255,
            green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: 1)
}

let sunlight = color(0xffd276)
let moonlight = color(0xdaebff)
let cloudColor = color(0xe3eef9)
let precipitation = color(0x9ad9ff)

func stroke(_ ctx: CGContext, _ from: CGPoint, _ to: CGPoint, _ ink: CGColor, _ width: CGFloat) {
    ctx.setStrokeColor(ink)
    ctx.setLineWidth(width)
    ctx.move(to: from)
    ctx.addLine(to: to)
    ctx.strokePath()
}

func rays(_ ctx: CGContext, at center: CGPoint, count: Int, inner: CGFloat,
          outer: CGFloat, ink: CGColor, width: CGFloat) {
    for i in 0..<count {
        let angle = CGFloat(i) * 2 * .pi / CGFloat(count)
        let dx = cos(angle)
        let dy = sin(angle)
        stroke(ctx, CGPoint(x: center.x + dx * inner, y: center.y + dy * inner),
               CGPoint(x: center.x + dx * outer, y: center.y + dy * outer), ink, width)
    }
}

func sun(_ ctx: CGContext, at center: CGPoint, radius: CGFloat) {
    ctx.setFillColor(sunlight)
    ctx.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius,
                               width: radius * 2, height: radius * 2))
    rays(ctx, at: center, count: 8, inner: radius + 4, outer: radius + 9,
         ink: sunlight, width: 2.5)
}

func moon(_ ctx: CGContext, x: CGFloat, y: CGFloat, factor: CGFloat) {
    ctx.saveGState()
    ctx.translateBy(x: x, y: y)
    ctx.scaleBy(x: factor, y: factor)
    ctx.setFillColor(moonlight)
    ctx.move(to: CGPoint(x: 24, y: 8))
    ctx.addCurve(to: CGPoint(x: 12, y: 38), control1: CGPoint(x: 10, y: 13),
                 control2: CGPoint(x: 5, y: 28))
    ctx.addCurve(to: CGPoint(x: 47, y: 29), control1: CGPoint(x: 22, y: 52),
                 control2: CGPoint(x: 43, y: 47))
    ctx.addCurve(to: CGPoint(x: 24, y: 8), control1: CGPoint(x: 25, y: 36),
                 control2: CGPoint(x: 20, y: 20))
    ctx.closePath()
    ctx.fillPath()
    ctx.restoreGState()
}

func cloud(_ ctx: CGContext, x: CGFloat = 0, y: CGFloat = 0, factor: CGFloat = 1) {
    ctx.saveGState()
    ctx.translateBy(x: x, y: y)
    ctx.scaleBy(x: factor, y: factor)
    ctx.setFillColor(cloudColor)
    ctx.move(to: CGPoint(x: 16, y: 38))
    ctx.addCurve(to: CGPoint(x: 14, y: 21), control1: CGPoint(x: 4, y: 38),
                 control2: CGPoint(x: 4, y: 22))
    ctx.addCurve(to: CGPoint(x: 37, y: 17), control1: CGPoint(x: 18, y: 8),
                 control2: CGPoint(x: 31, y: 6))
    ctx.addCurve(to: CGPoint(x: 48, y: 23), control1: CGPoint(x: 42, y: 16),
                 control2: CGPoint(x: 47, y: 19))
    ctx.addCurve(to: CGPoint(x: 44, y: 38), control1: CGPoint(x: 57, y: 28),
                 control2: CGPoint(x: 53, y: 38))
    ctx.closePath()
    ctx.fillPath()
    ctx.restoreGState()
}

func render(_ name: String, draw: (CGContext) -> Void) {
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                        bytesPerRow: size * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x: 0, y: CGFloat(size))
    ctx.scaleBy(x: 1, y: -1)
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    draw(ctx)
    let url = output.appendingPathComponent(name + ".png")
    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, ctx.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(destination))
}

render("clear-day") { sun($0, at: CGPoint(x: 28, y: 28), radius: 13) }
render("clear-night") { ctx in
    moon(ctx, x: 0, y: 0, factor: 1)
    rays(ctx, at: CGPoint(x: 40, y: 15), count: 4, inner: 0, outer: 4, ink: moonlight, width: 1.5)
}
render("partly-day") { ctx in
    sun(ctx, at: CGPoint(x: 19, y: 20), radius: 9)
    cloud(ctx, x: 11, y: 13, factor: 0.8)
}
render("partly-night") { ctx in
    moon(ctx, x: 1, y: -2, factor: 0.78)
    cloud(ctx, x: 11, y: 13, factor: 0.8)
}
render("cloud") { cloud($0, y: 3) }
render("fog") { ctx in
    cloud(ctx, y: -6)
    stroke(ctx, CGPoint(x: 10, y: 40), CGPoint(x: 38, y: 40), precipitation, 2.5)
    stroke(ctx, CGPoint(x: 19, y: 47), CGPoint(x: 47, y: 47), precipitation, 2.5)
}
render("rain") { ctx in
    cloud(ctx, y: -5)
    for x: CGFloat in [17, 29, 41] {
        stroke(ctx, CGPoint(x: x, y: 40), CGPoint(x: x - 3, y: 48), precipitation, 3)
    }
}
render("snow") { ctx in
    cloud(ctx, y: -6)
    for (x, y): (CGFloat, CGFloat) in [(17, 43), (28, 48), (40, 43)] {
        rays(ctx, at: CGPoint(x: x, y: y), count: 6, inner: 0, outer: 4,
             ink: moonlight, width: 1.75)
    }
}
render("storm") { ctx in
    cloud(ctx, y: -6)
    ctx.setFillColor(sunlight)
    ctx.move(to: CGPoint(x: 31, y: 33))
    for (x, y): (CGFloat, CGFloat) in [(23, 44), (29, 44), (25, 54),
                                        (38, 40), (31, 40), (35, 33)] {
        ctx.addLine(to: CGPoint(x: x, y: y))
    }
    ctx.closePath()
    ctx.fillPath()
}
