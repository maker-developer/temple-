// Dibuja el icono: un disco de acero con los colores del temple. Uso: swift tools/make_icon.swift salida.png
import AppKit

let espacio = CGColorSpace(name: CGColorSpace.sRGB)!
let c = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: espacio,
                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!

func color(_ hex: Int, _ alfa: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: espacio, components: [
        CGFloat((hex >> 16) & 255) / 255, CGFloat((hex >> 8) & 255) / 255, CGFloat(hex & 255) / 255, alfa
    ])!
}
func degradado(_ colores: [CGColor], _ lugares: [CGFloat]) -> CGGradient {
    CGGradient(colorsSpace: espacio, colors: colores as CFArray, locations: lugares)!
}
func circulo(_ radio: CGFloat) -> CGRect { CGRect(x: 512 - radio, y: 512 - radio, width: radio * 2, height: radio * 2) }

let centro = CGPoint(x: 512, y: 512)
let arriba = CGPoint(x: 512, y: 1024)
c.drawLinearGradient(degradado([color(0x3B434E), color(0x0D0F12)], [0, 1]), start: arriba, end: CGPoint(x: 512, y: 0), options: [])

c.saveGState()
c.setShadow(offset: CGSize(width: 0, height: -22), blur: 60, color: color(0x000000, 0.7))
c.setFillColor(color(0x9AA1AC)); c.fillEllipse(in: circulo(392))
c.restoreGState()

c.saveGState()
c.addEllipse(in: circulo(392)); c.clip()
c.drawRadialGradient(
    degradado([color(0x84BAD9), color(0x3B62C6), color(0x93407C), color(0xC9602B), color(0xE6A93C), color(0xF2D78F), color(0xC9CED6)],
              [0.28, 0.38, 0.50, 0.62, 0.74, 0.86, 0.97]),
    startCenter: centro, startRadius: 0, endCenter: centro, endRadius: 392, options: [.drawsAfterEndLocation])
c.setLineWidth(2)
for (i, r) in stride(from: CGFloat(116), through: 390, by: 5).enumerated() {
    c.setStrokeColor(i % 2 == 0 ? color(0xFFFFFF, 0.10) : color(0x000000, 0.10))
    c.strokeEllipse(in: circulo(r))
}
c.drawLinearGradient(degradado([color(0xFFFFFF, 0.34), color(0xFFFFFF, 0), color(0x000000, 0.32)], [0, 0.5, 1]),
                     start: CGPoint(x: 512, y: 904), end: CGPoint(x: 512, y: 120), options: [])
c.restoreGState()

c.setFillColor(color(0x0D0F12)); c.fillEllipse(in: circulo(104))
c.setStrokeColor(color(0xFFFFFF, 0.35)); c.setLineWidth(5); c.strokeEllipse(in: circulo(106))

let png = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
