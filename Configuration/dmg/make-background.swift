// Dibuja el fondo de la ventana del instalador DMG de NotchMac.
// Uso: swift make-background.swift <salida.png> <escala>
// El fondo mide 660×380 pt; con escala 2 se genera la versión Retina.
import AppKit

let args = CommandLine.arguments
guard args.count == 3, let scale = Int(args[2]) else {
    print("uso: make-background.swift salida.png escala"); exit(1)
}
let W: CGFloat = 660, H: CGFloat = 380
let px = (Int(W) * scale, Int(H) * scale)

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px.0, pixelsHigh: px.1,
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
rep.size = NSSize(width: W, height: H)
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
NSGraphicsContext.current?.imageInterpolation = .high

// Coordenadas: origen abajo-izquierda (AppKit). Finder usa origen arriba-izquierda,
// así que la fila de iconos (y=175 en Finder) queda en y = H-175 aquí.
let iconRowY = H - 175

// Fondo: gris muy claro, como las ventanas de macOS.
// Termina en blanco puro: si Finder oculta sus barras, la franja extra de abajo no se nota.
NSGradient(starting: NSColor(calibratedWhite: 0.94, alpha: 1),
           ending: NSColor(calibratedWhite: 1.0, alpha: 1))!
    .draw(in: NSRect(x: 0, y: 0, width: W, height: H), angle: -90)

// Identidad: el notch colgando del borde superior, igual que en el logo.
let notch = NSBezierPath()
let nw: CGFloat = 150, nh: CGFloat = 30, r: CGFloat = 12, f: CGFloat = 8
let nx = (W - nw) / 2
notch.move(to: NSPoint(x: nx - f, y: H))
notch.curve(to: NSPoint(x: nx, y: H - f), controlPoint1: NSPoint(x: nx - f / 3, y: H), controlPoint2: NSPoint(x: nx, y: H - f / 3))
notch.line(to: NSPoint(x: nx, y: H - nh + r))
notch.appendArc(withCenter: NSPoint(x: nx + r, y: H - nh + r), radius: r, startAngle: 180, endAngle: 270)
notch.line(to: NSPoint(x: nx + nw - r, y: H - nh))
notch.appendArc(withCenter: NSPoint(x: nx + nw - r, y: H - nh + r), radius: r, startAngle: 270, endAngle: 360)
notch.line(to: NSPoint(x: nx + nw, y: H - f))
notch.curve(to: NSPoint(x: nx + nw + f, y: H), controlPoint1: NSPoint(x: nx + nw, y: H - f / 3), controlPoint2: NSPoint(x: nx + nw + f / 3, y: H))
notch.close()
NSColor.black.setFill()
notch.fill()

func draw(_ text: String, size: CGFloat, weight: NSFont.Weight, color: NSColor, centerY: CGFloat) {
    let p = NSMutableParagraphStyle(); p.alignment = .center
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: color, .paragraphStyle: p,
    ]
    let s = NSAttributedString(string: text, attributes: attrs)
    let h = s.size().height
    s.draw(in: NSRect(x: 0, y: centerY - h / 2, width: W, height: h))
}

draw("Arrastra NotchMac a Aplicaciones", size: 19, weight: .semibold,
     color: NSColor(calibratedWhite: 0.11, alpha: 1), centerY: H - 68)

// Flecha entre el icono de la app (x=150) y Aplicaciones (x=510).
let arrowColor = NSColor(calibratedWhite: 0.55, alpha: 1)
arrowColor.setStroke()
let shaft = NSBezierPath()
shaft.lineWidth = 3
shaft.lineCapStyle = .round
shaft.move(to: NSPoint(x: 262, y: iconRowY))
shaft.line(to: NSPoint(x: 392, y: iconRowY))
shaft.stroke()
let head = NSBezierPath()
head.lineWidth = 3
head.lineCapStyle = .round
head.lineJoinStyle = .round
head.move(to: NSPoint(x: 380, y: iconRowY + 12))
head.line(to: NSPoint(x: 396, y: iconRowY))
head.line(to: NSPoint(x: 380, y: iconRowY - 12))
head.stroke()

// Instrucciones de primera apertura (la app no está notarizada).
NSColor(calibratedWhite: 0, alpha: 0.06).setFill()
NSBezierPath(roundedRect: NSRect(x: 70, y: 30, width: W - 140, height: 66), xRadius: 12, yRadius: 12).fill()
draw("¿macOS no deja abrirla la primera vez?", size: 12, weight: .semibold,
     color: NSColor(calibratedWhite: 0.2, alpha: 1), centerY: 79)
draw("Clic derecho sobre NotchMac en Aplicaciones → Abrir.", size: 11, weight: .regular,
     color: NSColor(calibratedWhite: 0.35, alpha: 1), centerY: 60)
draw("O bien: Ajustes del Sistema → Privacidad y seguridad → Abrir igualmente.", size: 11, weight: .regular,
     color: NSColor(calibratedWhite: 0.35, alpha: 1), centerY: 44)

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: args[1]))
