import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// The example collection's photos (`025` plan §14 D9), drawn here so that the
/// app ships no picture only a test launch uses. Each is a product photo of
/// something invented: no maker's name, and nothing downloaded or licensed.
///
/// Drawn once per launch: the measurements open the collection over and over.
enum UITestSeedPicture: CaseIterable {
    case boxCamera, boxCameraCloser, boxCameraOtherLight, amp, lens, rangefinder

    static let size = CGSize(width: 800, height: 600)

    private static let drawn = Result {
        try Dictionary(uniqueKeysWithValues: allCases.map { ($0, try $0.png()) })
    }

    func data() throws -> Data {
        guard let data = try Self.drawn.get()[self] else { throw PictureFailure() }
        return data
    }

    private func png() throws -> Data {
        let fromLeft = Vector(-0.52, 0.62, 0.59), fromRight = Vector(0.62, 0.58, 0.45)
        let studio = switch self {
        case .boxCamera: try Studio(turn: -27, tilt: 14, floor: CGPoint(x: 410, y: 152), scale: 1.33, light: fromLeft)
        case .boxCameraCloser: try Studio(turn: -27, tilt: 14, floor: CGPoint(x: 500, y: 10), scale: 2.3, light: fromLeft)
        case .boxCameraOtherLight: try Studio(turn: -27, tilt: 14, floor: CGPoint(x: 406, y: 152), scale: 1.33, light: fromRight, exposure: 0.92)
        case .amp: try Studio(turn: -24, tilt: 11, floor: CGPoint(x: 392, y: 130), scale: 1.23, light: fromLeft)
        case .lens: try Studio(turn: 0, tilt: 24, floor: CGPoint(x: 385, y: 152), scale: 1.42, light: fromLeft)
        case .rangefinder: try Studio(turn: -17, tilt: 13, floor: CGPoint(x: 405, y: 172), scale: 1.42, light: fromLeft)
        }
        switch self {
        case .boxCamera, .boxCameraCloser, .boxCameraOtherLight: studio.drawBoxCamera()
        case .amp: studio.drawAmp()
        case .lens: studio.drawLens()
        case .rangefinder: studio.drawRangefinder()
        }
        return try studio.finishedPNG()
    }
}

private struct PictureFailure: Error {}

private typealias Vector = SIMD3<Double>

private func dot(_ a: Vector, _ b: Vector) -> Double { (a * b).sum() }
private func unit(_ a: Vector) -> Vector { a / dot(a, a).squareRoot() }
private func smooth(_ from: Double, _ to: Double, _ x: Double) -> Double {
    let t = min(max((x - from) / (to - from), 0), 1)
    return t * t * (3 - 2 * t)
}

/// How a surface answers the light. `mirror` is how much of the studio it
/// reflects, which is what makes metal read as metal.
private struct Material {
    var color: Vector
    var shine = 0.0
    var polish = 20.0
    var mirror = 0.0

    static let satinChrome = Material(color: Vector(0.82, 0.815, 0.80), shine: 0.24, polish: 14, mirror: 0.5)
    static let blackPaint = Material(color: Vector(0.075, 0.075, 0.08), shine: 0.42, polish: 16, mirror: 0.10)
    static let blackMetal = Material(color: Vector(0.10, 0.10, 0.105), shine: 0.34, polish: 9, mirror: 0.06)
    static let leather = Material(color: Vector(0.105, 0.10, 0.10), shine: 0.16, polish: 5)
    static let tolex = Material(color: Vector(0.12, 0.112, 0.108), shine: 0.14, polish: 5)
    static let brass = Material(color: Vector(0.74, 0.56, 0.28), shine: 0.4, polish: 12, mirror: 0.3)
    static let insideBlack = Material(color: Vector(0.035, 0.035, 0.04), shine: 0.22, polish: 12, mirror: 0.03)
}

/// A flat place in the scene to draw on, and the direction out of it.
private struct Plane {
    let origin, right, up, out: Vector

    /// Facing the camera, `z` in front of the middle of the thing.
    static func front(x: Double = 0, y: Double = 0, z: Double) -> Plane {
        Plane(origin: Vector(x, y, z), right: Vector(1, 0, 0), up: Vector(0, 1, 0), out: Vector(0, 0, 1))
    }
    static func side(x: Double) -> Plane {
        Plane(origin: Vector(x, 0, 0), right: Vector(0, 0, -1), up: Vector(0, 1, 0), out: Vector(1, 0, 0))
    }
    /// Lying flat, `y` above the ground.
    static func level(x: Double = 0, y: Double = 0, z: Double = 0) -> Plane {
        Plane(origin: Vector(x, y, z), right: Vector(1, 0, 0), up: Vector(0, 0, -1), out: Vector(0, 1, 0))
    }

    func raised(_ height: Double) -> Plane { Plane(origin: origin + out * height, right: right, up: up, out: out) }
    func point(_ p: CGPoint) -> Vector { origin + right * p.x + up * p.y }
}

/// A convex outline on a plane, with the direction each point faces.
private struct Outline {
    let points: [(at: CGPoint, faces: CGVector)]

    static func circle(_ radius: Double) -> Outline {
        Outline(points: stride(from: 0.0, to: 360, by: 5).map { corner(.zero, radius, $0) })
    }

    static func box(_ width: Double, _ depth: Double, corner radius: Double) -> Outline {
        let x = width / 2 - radius, y = depth / 2 - radius
        let corners = [(x, y, 0.0), (-x, y, 90), (-x, -y, 180), (x, -y, 270)]
        return Outline(points: corners.flatMap { x, y, start in
            stride(from: start, through: start + 90, by: 7.5).map { corner(CGPoint(x: x, y: y), radius, $0) }
        })
    }

    private static func corner(_ center: CGPoint, _ radius: Double, _ degrees: Double) -> (at: CGPoint, faces: CGVector) {
        let angle = degrees * .pi / 180, x = cos(angle), y = sin(angle)
        return (CGPoint(x: center.x + radius * x, y: center.y + radius * y), CGVector(dx: x, dy: y))
    }
}

/// One thing on a pale seamless ground, under one soft light, seen from far
/// enough away that parallel edges stay parallel. That makes every flat face an
/// affine transform, so CoreGraphics draws it as it is.
private final class Studio {
    private let context: CGContext
    private let space: CGColorSpace
    private let turn, tilt, scale, exposure: Double
    private let floor: CGPoint
    private let light, eye: Vector
    private var noise = Noise()

    init(turn: Double, tilt: Double, floor: CGPoint, scale: Double, light: Vector, exposure: Double = 1) throws {
        let size = UITestSeedPicture.size
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(
                  data: nil, width: Int(size.width), height: Int(size.height),
                  bitsPerComponent: 8, bytesPerRow: 0, space: space,
                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
              )
        else { throw PictureFailure() }
        self.space = space
        self.context = context
        self.turn = turn * .pi / 180
        self.tilt = tilt * .pi / 180
        self.floor = floor
        self.scale = scale
        self.light = unit(light)
        self.exposure = exposure
        eye = Vector(0, sin(self.tilt), cos(self.tilt))
        drawGround()
    }

    func finishedPNG() throws -> Data {
        // Film grain, which also keeps the soft gradients from banding.
        if let grain = noise.tile(strength: 0.026, embossed: false) {
            context.draw(grain, in: CGRect(x: 0, y: 0, width: 256, height: 256), byTiling: true)
        }
        let data = NSMutableData()
        guard let image = context.makeImage(),
              let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)
        else { throw PictureFailure() }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw PictureFailure() }
        return data as Data
    }

    // MARK: The four things

    func drawBoxCamera() {
        let body = Outline.box(236, 170, corner: 9), back = Outline.box(226, 74, corner: 8)
        let backPlane = Plane.level(y: 10, z: -124)
        cast([(body, .level(), 256), (back, .level(z: -124), 236)], barrel: (102, .front(y: 118, z: 175)))

        // The film back, behind the body.
        solid(back, on: backPlane, height: 220, .satinChrome)
        panel(CGRect(x: 94, y: 24, width: 60, height: 192), on: .side(x: 113), .leather, corner: 4, grain: 0.5)

        solid(body, on: .level(y: 4), height: 246, .satinChrome)
        panel(CGRect(x: -105, y: 18, width: 210, height: 218), on: .front(z: 85), .leather, corner: 6, grain: 0.5)
        panel(CGRect(x: -74, y: 18, width: 148, height: 196), on: .side(x: 118), .leather, corner: 6, grain: 0.5)
        // The rail an accessory slides onto.
        panel(CGRect(x: -60, y: 196, width: 120, height: 11), on: .side(x: 120), .satinChrome, corner: 2)

        // The folded finder.
        solid(.box(206, 150, corner: 7), on: .level(y: 250, z: -4), height: 9, .blackMetal)
        solid(.box(190, 138, corner: 9), on: .level(y: 259, z: -4), height: 25, .blackPaint)
        panel(CGRect(x: -80, y: -54, width: 160, height: 108), on: .level(y: 284, z: -4), .leather, corner: 6, grain: 0.4)

        let mount = Plane.front(y: 124, z: 85)
        shadow(of: 100, on: mount, length: 74, within: CGRect(x: -118, y: -120, width: 236, height: 246))
        tube(100, on: mount, from: 0, to: 12, .blackPaint)
        tube(95, on: mount, from: 12, to: 44, .satinChrome, ribs: 90)
        tube(88, on: mount, from: 44, to: 60, .blackMetal, marks: 40)
        tube(84, on: mount, from: 60, to: 84, .satinChrome)
        front(84, on: mount.raised(84), glass: 50, rim: .satinChrome)
    }

    func drawAmp() {
        let cabinet = Outline.box(400, 170, corner: 10)
        cast([(cabinet, .level(), 306)], barrel: nil)
        for x in [-165.0, 165] { solid(.box(34, 120, corner: 8), on: .level(x: x), height: 10, .insideBlack) }

        solid(cabinet, on: .level(y: 9), height: 297, .tolex, grain: 0.32)

        // The controls, set into the top.
        panel(CGRect(x: -165, y: 26, width: 330, height: 40), on: .level(y: 306), Material(color: Vector(0.34, 0.12, 0.10), shine: 0.3), corner: 3)
        for x in stride(from: -140.0, through: 140, by: 40) {
            solid(.circle(9), on: .level(x: x, y: 306, z: -46), height: 13, .insideBlack)
        }

        let front = Plane.front(z: 85)
        grilleCloth(CGRect(x: -182, y: 26, width: 364, height: 206), on: front)
        // Gold piping, over the cloth and around it.
        panel(CGRect(x: -184, y: 236, width: 368, height: 5), on: front, .brass, corner: 2)
        for x in [-187.0, 182] { panel(CGRect(x: x, y: 24, width: 4, height: 214), on: front, .brass, corner: 2) }
        panel(CGRect(x: -186, y: 22, width: 372, height: 4), on: front, .brass, corner: 2)

        // Metal corners.
        for (x, y) in [(-200.0, 9.0), (170, 9), (-200, 276), (170, 276)] {
            panel(CGRect(x: x + 1, y: y + 1, width: 28, height: 28), on: front, .blackPaint, corner: 9)
        }
        strapHandle()
    }

    func drawLens() {
        let base = Plane.level()
        cast([(.circle(92), base, 236)], barrel: nil)
        tube(78, on: base, from: 0, to: 12, .satinChrome)
        tube(92, on: base, from: 12, to: 34, .blackMetal)
        tube(97, on: base, from: 34, to: 62, .blackPaint, ribs: 72)
        tube(94, on: base, from: 62, to: 92, .blackMetal, marks: 48)
        tube(101, on: base, from: 92, to: 158, .blackPaint, ribs: 54)
        tube(98, on: base, from: 158, to: 176, .blackMetal, marks: 30)
        tube(104, on: base, from: 176, to: 238, .blackPaint)
        front(104, on: base.raised(238), glass: 78, rim: .blackPaint)
    }

    func drawRangefinder() {
        let body = Outline.box(410, 88, corner: 42)
        cast([(body, .level(), 214)], barrel: (72, .front(x: -12, y: 98, z: 130)))

        solid(body, on: .level(y: 2), height: 24, .satinChrome)
        solid(.box(406, 84, corner: 41), on: .level(y: 26), height: 124, .leather, grain: 0.42)
        solid(body, on: .level(y: 150), height: 58, .satinChrome)

        let face = Plane.front(z: 44)
        window(CGRect(x: 104, y: 166, width: 56, height: 29), on: face)
        window(CGRect(x: 34, y: 169, width: 40, height: 22), on: face, frosted: true)
        window(CGRect(x: -62, y: 172, width: 18, height: 15), on: face)

        // The dials on top.
        solid(.box(58, 34, corner: 3), on: .level(x: -4, y: 208), height: 5, .satinChrome)
        solid(.circle(25), on: .level(x: -92, y: 208), height: 15, .satinChrome)
        solid(.circle(17), on: .level(x: -144, y: 208), height: 9, .satinChrome)
        solid(.circle(8), on: .level(x: -144, y: 217), height: 7, .blackMetal)
        solid(.circle(23), on: .level(x: 150, y: 208), height: 13, .satinChrome)

        let mount = Plane.front(x: -12, y: 100, z: 44)
        shadow(of: 80, on: mount, length: 66, within: CGRect(x: -180, y: -98, width: 370, height: 206))
        tube(80, on: mount, from: 0, to: 9, .satinChrome)
        tube(72, on: mount, from: 9, to: 26, .blackMetal, marks: 34)
        tube(76, on: mount, from: 26, to: 46, .blackPaint, ribs: 60)
        tube(68, on: mount, from: 46, to: 74, .blackMetal, marks: 26)
        front(68, on: mount.raised(74), glass: 41, rim: .blackPaint)
    }

    // MARK: Parts

    /// The end of a lens: its rim, the steps down inside it, and the glass.
    private func front(_ radius: Double, on plane: Plane, glass: Double, rim: Material) {
        ring(from: radius, to: radius - 5, on: plane, faces: 0.7, rim)
        ring(from: radius - 5, to: radius - 11, on: plane, faces: 0.1, .blackMetal)
        let steps = 6, inside = radius - 11
        for step in 0..<steps {
            let outer = inside + (glass - inside) * Double(step) / Double(steps)
            let inner = inside + (glass - inside) * Double(step + 1) / Double(steps)
            ring(from: outer, to: inner + 1.4, on: plane, faces: -0.75, .insideBlack)
            ring(from: inner + 1.4, to: inner, on: plane, faces: -0.2, .blackMetal)
        }

        on(plane) {
            let disc = CGRect(x: -glass, y: -glass, width: 2 * glass, height: 2 * glass)
            context.addEllipse(in: disc)
            context.clip()
            radial([(0, 0.13, 0.11, 0.17, 1), (0.42, 0.05, 0.06, 0.11, 1), (0.8, 0.03, 0.035, 0.06, 1), (1, 0.01, 0.01, 0.015, 1)],
                   at: .zero, radius: glass)
            // The coating, and the light seen twice: once in the front of the
            // glass and once, upside down and warm, in its back.
            let side: Double = light.x < 0 ? -1 : 1
            radial([(0, 0.30, 0.24, 0.62, 0.55), (0.6, 0.18, 0.16, 0.42, 0.22), (1, 0.1, 0.1, 0.3, 0)],
                   at: CGPoint(x: side * glass * 0.34, y: glass * 0.36), radius: glass * 0.8)
            radial([(0, 0.92, 0.55, 0.30, 0.42), (0.5, 0.6, 0.25, 0.25, 0.16), (1, 0.4, 0.1, 0.2, 0)],
                   at: CGPoint(x: -side * glass * 0.38, y: -glass * 0.42), radius: glass * 0.42)
            let window = CGRect(x: side * glass * 0.40 - glass * 0.17, y: glass * 0.27, width: glass * 0.34, height: glass * 0.36)
            blurred(CGPath(roundedRect: window, cornerWidth: glass * 0.09, cornerHeight: glass * 0.09, transform: nil),
                    on: plane, gray(1, 0.72), blur: glass * 0.09 * scale)
        }
        // The last bright edge, where the glass meets its mount.
        ring(from: glass + 0.8, to: glass - 0.8, on: plane, faces: -0.9, .blackPaint)
    }

    /// A cylinder standing on `plane`, with grip ribs or engraved marks.
    private func tube(_ radius: Double, on plane: Plane, from: Double, to: Double, _ material: Material, ribs: Int = 0, marks: Int = 0) {
        // Where one part meets the next there is a dark line. The part itself
        // then hides the far half of it.
        stroke(.circle(radius), on: plane.raised(from), gray(0, 0.6), width: 2.6)
        solid(.circle(radius), on: plane.raised(from), height: to - from, material)
        for index in 0..<(ribs + marks) {
            let angle = 2 * .pi * Double(index) / Double(ribs + marks)
            let at = CGPoint(x: radius * cos(angle), y: radius * sin(angle))
            let faces = turned(plane.right * cos(angle) + plane.up * sin(angle))
            let facing = dot(faces, eye)
            guard facing > 0.04 else { continue }
            if ribs > 0 {
                let pitch = 2 * .pi * radius / Double(ribs)
                line(plane.raised(from + 3).point(at), plane.raised(to - 3).point(at), gray(0, 0.6), width: pitch * 0.5 * facing)
                let beside = CGPoint(x: radius * cos(angle + 1.6 / radius * pitch / 4), y: radius * sin(angle + 1.6 / radius * pitch / 4))
                line(plane.raised(from + 3).point(beside), plane.raised(to - 3).point(beside),
                     gray(1, 0.10 + 0.25 * max(0, dot(faces, light))), width: pitch * 0.16 * facing)
            } else {
                let length = index.isMultiple(of: 4) ? 0.45 : 0.22
                line(plane.raised(from + 3).point(at), plane.raised(from + 3 + (to - from) * length).point(at),
                     gray(0.93, 0.75 * facing), width: 1.3 * facing)
            }
        }
    }

    /// Diamond cloth, each thread a light and a dark one.
    private func grilleCloth(_ rect: CGRect, on plane: Plane) {
        on(plane) {
            context.clip(to: rect)
            linear([(0, 0.44, 0.31, 0.21, 1), (0.55, 0.35, 0.235, 0.16, 1), (1, 0.23, 0.15, 0.105, 1)],
                   from: CGPoint(x: rect.minX, y: rect.maxY), to: CGPoint(x: rect.maxX, y: rect.minY))
            let step = 13.0
            for (color, width, shift) in [(gray(0.05, 0.42), 3.4, 0.0), (rgb(0.86, 0.72, 0.50, 0.50), 1.3, 2.2)] {
                context.setStrokeColor(color)
                context.setLineWidth(width)
                for x in stride(from: rect.minX - rect.height, through: rect.maxX, by: step) {
                    context.move(to: CGPoint(x: x + shift, y: rect.minY))
                    context.addLine(to: CGPoint(x: x + shift + rect.height * 0.62, y: rect.maxY))
                    context.move(to: CGPoint(x: x + shift + rect.height * 0.62, y: rect.minY))
                    context.addLine(to: CGPoint(x: x + shift, y: rect.maxY))
                }
                context.strokePath()
            }
        }
        // The speaker behind it pushes no light through, so the cloth is
        // darker under the top edge, where the frame shades it.
        insideEdge(rect, on: plane, corner: 1, depth: 12)
        on(plane) { texture(CGPath(rect: rect, transform: nil), strength: 0.22) }
    }

    private func strapHandle() {
        let top = Plane.level(y: 306).point(CGPoint(x: 0, y: -26))
        let path = CGMutablePath()
        path.move(to: project(top + Vector(-74, 2, 0)))
        path.addCurve(
            to: project(top + Vector(74, 2, 0)),
            control1: project(top + Vector(-52, 30, 0)), control2: project(top + Vector(52, 30, 0))
        )
        blurred(path.copy(strokingWithWidth: 16, lineCap: .round, lineJoin: .round, miterLimit: 1), gray(0, 0.5), blur: 7, by: CGVector(dx: 7, dy: -10))
        for (width, color) in [(19.0, gray(0.07, 1)), (13, gray(0.16, 1)), (5, gray(0.34, 0.8))] {
            context.addPath(path)
            context.setLineCap(.round)
            context.setLineWidth(width)
            context.setStrokeColor(color)
            context.strokePath()
        }
        for x in [-74.0, 74] {
            solid(.box(26, 24, corner: 4), on: .level(x: x, y: 306, z: 26), height: 8, .brass)
        }
    }

    /// A small window in a camera's face.
    private func window(_ rect: CGRect, on plane: Plane, frosted: Bool = false) {
        panel(rect.insetBy(dx: -4, dy: -4), on: plane, .blackPaint, corner: 5)
        on(plane) {
            context.addPath(CGPath(roundedRect: rect, cornerWidth: 3, cornerHeight: 3, transform: nil))
            context.clip()
            let stops: [Stop] = frosted
                ? [(0, 0.80, 0.80, 0.76, 1), (1, 0.45, 0.45, 0.43, 1)]
                : [(0, 0.50, 0.55, 0.66, 1), (0.4, 0.13, 0.15, 0.22, 1), (0.75, 0.04, 0.05, 0.08, 1), (1, 0.16, 0.13, 0.14, 1)]
            linear(stops, from: CGPoint(x: rect.minX, y: rect.maxY), to: CGPoint(x: rect.maxX, y: rect.minY))
        }
        insideEdge(rect, on: plane, corner: 3, depth: 3)
    }

    /// A panel let into a face: its own material, falling off away from the
    /// light, with a thin shadow under its upper edge.
    private func panel(_ rect: CGRect, on plane: Plane, _ material: Material, corner: Double, grain: Double = 0) {
        let shape = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
        let color = shade(plane.out, material)
        on(plane) {
            context.addPath(shape)
            context.clip()
            let far = light.x < 0
            linear([stop(0, color * 1.32), stop(0.5, color), stop(1, color * 0.68)],
                   from: CGPoint(x: far ? rect.minX : rect.maxX, y: rect.maxY), to: CGPoint(x: far ? rect.maxX : rect.minX, y: rect.minY))
        }
        if grain > 0 { on(plane) { texture(CGPath(rect: rect, transform: nil), strength: grain) } }
        insideEdge(rect, on: plane, corner: corner, depth: min(4, rect.height / 4))
    }

    private func insideEdge(_ rect: CGRect, on plane: Plane, corner: Double, depth: Double) {
        let shape = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)
        on(plane) {
            context.addPath(shape)
            context.clip()
            context.addPath(shape)
            context.setLineWidth(1.6)
            context.setShadow(offset: CGSize(width: light.x < 0 ? depth / 2 : -depth / 2, height: -depth), blur: depth * 2, color: gray(0, 0.75))
            context.setStrokeColor(gray(0, 0.6))
            context.strokePath()
        }
    }

    private func texture(_ shape: CGPath, strength: Double) {
        guard let tile = noise.tile(strength: strength, embossed: true) else { return }
        context.saveGState()
        context.addPath(shape)
        context.clip()
        context.draw(tile, in: CGRect(x: 0, y: 0, width: 170, height: 170), byTiling: true)
        context.restoreGState()
    }

    // MARK: Solids

    /// `outline` raised off its plane: its sides, then its end with a worn
    /// edge that catches the light.
    private func solid(_ outline: Outline, on plane: Plane, height: Double, _ material: Material, grain: Double = 0) {
        let ends = [plane, plane.raised(height)]
        let points = ends.map { end in outline.points.map { project(end.point($0.at)) } }
        let along = CGVector(dx: points[1][0].x - points[0][0].x, dy: points[1][0].y - points[0][0].y)
        let length = max((along.dx * along.dx + along.dy * along.dy).squareRoot(), 0.001)
        let across = CGVector(dx: along.dy / length, dy: -along.dx / length)

        // Every line up the side is parallel, so one straight gradient across
        // them shades the whole curve exactly.
        let seen = zip(outline.points, points[0]).compactMap { point, at -> (place: Double, color: Vector)? in
            let faces = plane.right * point.faces.dx + plane.up * point.faces.dy
            guard dot(turned(faces), eye) > -0.02 else { return nil }
            return (at.x * across.dx + at.y * across.dy, shade(faces, material))
        }.sorted { $0.place < $1.place }
        if let first = seen.first?.place, let last = seen.last?.place, last - first > 0.5 {
            context.saveGState()
            context.addPath(hull(points[0] + points[1]))
            context.clip()
            linear(seen.map { stop(($0.place - first) / (last - first), $0.color) },
                   from: CGPoint(x: first * across.dx, y: first * across.dy), to: CGPoint(x: last * across.dx, y: last * across.dy))
            context.restoreGState()
        }

        // After both, so that it runs over the edge with no seam.
        defer {
            if grain > 0 { texture(hull(points[0] + points[1]), strength: grain) }
        }
        let end = shade(plane.out, material)
        let bounds = hull(points[1]).boundingBox
        context.saveGState()
        context.addPath(hull(points[1]))
        context.clip()
        let left = light.x < 0
        linear([stop(0, end * 1.14), stop(1, end * 0.84)],
               from: CGPoint(x: left ? bounds.minX : bounds.maxX, y: bounds.maxY), to: CGPoint(x: left ? bounds.maxX : bounds.minX, y: bounds.minY))
        context.restoreGState()
        stroke(outline, on: ends[1], cg(shade(unit(plane.out + Vector(0, 0.5, 0.5)), material) * 1.25 + 0.05, 0.8), width: 1.3)
    }

    /// A ring seen end on, leaning outward (`faces` above 0) or into the hole.
    private func ring(from outer: Double, to inner: Double, on plane: Plane, faces: Double, _ material: Material) {
        on(plane) {
            context.addEllipse(in: CGRect(x: -outer, y: -outer, width: 2 * outer, height: 2 * outer))
            context.addEllipse(in: CGRect(x: -inner, y: -inner, width: 2 * inner, height: 2 * inner))
            context.clip(using: .evenOdd)
            let stops = (0...48).map { index -> Stop in
                let angle = 2 * .pi * Double(index) / 48
                let around = plane.right * cos(angle) + plane.up * sin(angle)
                return stop(Double(index) / 48, shade(around * faces + plane.out * (1 - faces * faces).squareRoot(), material))
            }
            if let gradient = gradient(stops) { CGContextDrawConicGradient(context, gradient, .zero, 0) }
        }
    }

    private func stroke(_ outline: Outline, on plane: Plane, _ color: CGColor, width: Double) {
        context.addLines(between: outline.points.map { project(plane.point($0.at)) })
        context.closePath()
        context.setLineWidth(width)
        context.setStrokeColor(color)
        context.strokePath()
    }

    private func line(_ from: Vector, _ to: Vector, _ color: CGColor, width: Double) {
        context.move(to: project(from))
        context.addLine(to: project(to))
        context.setLineCap(.butt)
        context.setLineWidth(width * scale)
        context.setStrokeColor(color)
        context.strokePath()
    }

    // MARK: Light and shadow

    private func drawGround() {
        let size = UITestSeedPicture.size
        let left = light.x < 0
        let near = CGPoint(x: left ? 0 : size.width, y: size.height), far = CGPoint(x: left ? size.width : 0, y: 0)
        linear([stop(0, Vector(0.925, 0.91, 0.88) * exposure), stop(0.55, Vector(0.875, 0.855, 0.82) * exposure),
                stop(1, Vector(0.70, 0.67, 0.625) * exposure)], from: near, to: far)
        // The bend of the seamless paper, and the pool of light on it.
        linear([(0, 0.45, 0.41, 0.36, 0), (0.5, 0.45, 0.41, 0.36, 0.10), (1, 0.45, 0.41, 0.36, 0)],
               from: CGPoint(x: 0, y: floor.y + 90), to: CGPoint(x: 0, y: floor.y + 260))
        radial([(0, 1, 0.985, 0.95, 0.5), (1, 1, 0.985, 0.95, 0)],
               at: CGPoint(x: floor.x + (left ? -170 : 170), y: floor.y + 10), radius: 420)
    }

    /// The shadow on the ground: long and faint from what is high up, short and
    /// dark where the thing touches.
    private func cast(_ solids: [(outline: Outline, plane: Plane, height: Double)], barrel: (radius: Double, plane: Plane)?) {
        for (reach, blur, alpha) in [(1.0, 46.0, 0.10), (0.7, 34, 0.12), (0.42, 22, 0.15), (0.2, 13, 0.20), (0.06, 6, 0.42)] {
            let path = CGMutablePath()
            for solid in solids {
                let corners = solid.outline.points.map { solid.plane.point($0.at) }
                path.addPath(hull((corners + corners.map { $0 + Vector(0, solid.height * reach, 0) }).map(onGround)))
            }
            if let barrel, reach > 0.3 {
                path.addPath(hull(Outline.circle(barrel.radius).points.map { barrel.plane.point($0.at) }.filter { $0.y < 250 * reach }.map(onGround)))
            }
            blurred(path, rgb(0.16, 0.12, 0.08, alpha), blur: blur * scale)
        }
    }

    /// Where the light throws a point on the ground.
    private func onGround(_ point: Vector) -> CGPoint {
        let at = turned(point)
        return place(Vector(at.x - light.x / light.y * at.y, 0, at.z - light.z / light.y * at.y))
    }

    /// The shadow a lens throws on the body it stands out from.
    private func shadow(of radius: Double, on plane: Plane, length: Double, within: CGRect) {
        let right = dot(light, turned(plane.right)), up = dot(light, turned(plane.up)), out = dot(light, turned(plane.out))
        on(plane) {
            context.clip(to: within)
            for (reach, alpha) in [(0.25, 0.5), (0.6, 0.4), (1, 0.3)] {
                let center = CGPoint(x: -right / out * length * reach, y: -up / out * length * reach)
                blurred(CGPath(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius), transform: nil),
                        on: plane, gray(0, alpha), blur: 8 + 16 * reach)
            }
        }
    }

    private func shade(_ faces: Vector, _ material: Material) -> Vector {
        let normal = turned(faces)
        let lit = 0.30 + 0.16 * normal.y + 0.86 * max(0, dot(normal, light)) + 0.10 * max(0, -normal.x * light.x)
        let bounce = normal * (2 * dot(normal, eye)) - eye
        // What a mirror would show: pale paper below, a dark room at eye level,
        // the ceiling, and the big soft light.
        var room = 0.42 + 0.22 * smooth(0, 0.9, bounce.y) + 0.24 * smooth(0, 0.7, -bounce.y)
        room -= 0.24 * smooth(0.35, 1, abs(bounce.x)) * (bounce.x * light.x > 0 ? 0.3 : 1)
        room += 0.62 * smooth(0.45, 0.92, dot(bounce, light))
        // The light is tall, so an upright edge catches it along its length,
        // and a white card opposite gives the far edge a thin line.
        let half = unit(light + eye), upright = unit(Vector(half.x, 0, half.z))
        let glint = material.shine * (
            pow(max(0, dot(normal, half)), material.polish)
                + 0.45 * pow(max(0, dot(normal, upright)), material.polish * 3)
                + 0.6 * pow(max(0, light.x < 0 ? normal.x : -normal.x), 9)
        )
        let warm = Vector(1, 0.985, 0.955)
        let metal = (material.color * 0.7 + 0.3) * room
        return ((material.color * lit) * (1 - material.mirror) + metal * material.mirror + glint) * warm * exposure
    }

    // MARK: From the scene to the picture

    private func turned(_ v: Vector) -> Vector {
        Vector(v.x * cos(turn) + v.z * sin(turn), v.y, v.z * cos(turn) - v.x * sin(turn))
    }
    private func place(_ v: Vector) -> CGPoint {
        CGPoint(x: floor.x + scale * v.x, y: floor.y + scale * (v.y * cos(tilt) - v.z * sin(tilt)))
    }
    private func project(_ v: Vector) -> CGPoint { place(turned(v)) }

    private func transform(_ plane: Plane) -> CGAffineTransform {
        let o = project(plane.origin), x = project(plane.origin + plane.right), y = project(plane.origin + plane.up)
        return CGAffineTransform(a: x.x - o.x, b: x.y - o.y, c: y.x - o.x, d: y.y - o.y, tx: o.x, ty: o.y)
    }
    private func on(_ plane: Plane, _ draw: () -> Void) {
        context.saveGState()
        context.concatenate(transform(plane))
        draw()
        context.restoreGState()
    }

    // MARK: Paint

    private typealias Stop = (at: Double, red: Double, green: Double, blue: Double, alpha: Double)

    /// Too bright a color is dimmed as a whole, so that brass stays brass.
    private func stop(_ at: Double, _ color: Vector) -> Stop {
        let shown = color / max(1, color.max())
        return (at, shown.x, shown.y, shown.z, 1)
    }
    private func rgb(_ red: Double, _ green: Double, _ blue: Double, _ alpha: Double) -> CGColor {
        CGColor(srgbRed: min(max(red, 0), 1), green: min(max(green, 0), 1), blue: min(max(blue, 0), 1), alpha: alpha)
    }
    private func cg(_ color: Vector, _ alpha: Double) -> CGColor { rgb(color.x, color.y, color.z, alpha) }
    private func gray(_ white: Double, _ alpha: Double) -> CGColor { rgb(white, white, white, alpha) }

    private func gradient(_ stops: [Stop]) -> CGGradient? {
        CGGradient(colorsSpace: space, colors: stops.map { rgb($0.red, $0.green, $0.blue, $0.alpha) } as CFArray, locations: stops.map { CGFloat($0.at) })
    }
    private func linear(_ stops: [Stop], from: CGPoint, to: CGPoint) {
        guard let gradient = gradient(stops) else { return }
        context.drawLinearGradient(gradient, start: from, end: to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    private func radial(_ stops: [Stop], at center: CGPoint, radius: Double) {
        guard let gradient = gradient(stops) else { return }
        context.drawRadialGradient(gradient, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
    }

    /// Only the blur of a path: CoreGraphics blurs a shadow and nothing else, so
    /// the path itself is drawn off the picture and its shadow lands on it.
    private func blurred(_ path: CGPath, on plane: Plane? = nil, _ color: CGColor, blur: Double, by offset: CGVector = .zero) {
        let away = 4000.0
        var move = (plane.map(transform) ?? .identity).concatenating(CGAffineTransform(translationX: away, y: 0))
        guard let moved = path.copy(using: &move) else { return }
        context.saveGState()
        context.concatenate(context.ctm.inverted())
        context.setShadow(offset: CGSize(width: offset.dx - away, height: offset.dy), blur: blur, color: color)
        context.setFillColor(gray(0, 1))
        context.addPath(moved)
        context.fillPath()
        context.restoreGState()
    }

    private func hull(_ points: [CGPoint]) -> CGPath {
        let sorted = points.sorted { ($0.x, $0.y) < ($1.x, $1.y) }
        func half(_ points: [CGPoint]) -> [CGPoint] {
            var kept: [CGPoint] = []
            for p in points {
                while kept.count > 1 {
                    let a = kept[kept.count - 2], b = kept[kept.count - 1]
                    guard (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x) <= 0 else { break }
                    kept.removeLast()
                }
                kept.append(p)
            }
            return Array(kept.dropLast())
        }
        let path = CGMutablePath()
        path.addLines(between: half(sorted) + half(sorted.reversed()))
        path.closeSubpath()
        return path
    }
}

/// Film grain, and the pebble of leather and vinyl. Its own generator, so a
/// picture is the same on every run.
private struct Noise {
    private static let side = 256
    private var state: UInt64 = 0x025

    private mutating func next() -> Double {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return Double(state >> 40) / Double(1 << 24)
    }

    /// A seamless square of light and dark specks.
    mutating func tile(strength: Double, embossed: Bool) -> CGImage? {
        let side = Self.side
        let heights = (0..<(side * side)).map { _ in next() }
        var bytes = [UInt8](repeating: 0, count: side * side * 4)
        for y in 0..<side {
            for x in 0..<side {
                func height(_ dx: Int, _ dy: Int) -> Double {
                    heights[((y + dy + side) % side) * side + (x + dx + side) % side]
                }
                let level = embossed
                    ? (height(0, 0) + height(1, 0) + height(0, 1) + height(1, 1) - height(2, 2) - height(3, 2) - height(2, 3) - height(3, 3)) / 2.4
                    : height(0, 0) * 2 - 1
                let alpha = UInt8(min(abs(level) * strength, 1) * 255)
                let at = (y * side + x) * 4
                // Premultiplied: a light speck is white, a dark one black.
                let color = level > 0 ? alpha : 0
                bytes[at] = color
                bytes[at + 1] = color
                bytes[at + 2] = color
                bytes[at + 3] = alpha
            }
        }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(
            width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent
        )
    }
}
