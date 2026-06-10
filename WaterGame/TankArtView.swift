import SwiftUI

/// The printed cartoon backdrop inside the water tank:
/// underwater gradient, seaweed mound, coral, and the frog with a megaphone.
struct TankArtView: View {
    var body: some View {
        Canvas { ctx, size in
            let w = size.width
            let h = size.height

            // water background
            ctx.fill(
                Path(CGRect(origin: .zero, size: size)),
                with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xCFEFF2), Color(hex: 0x93DAD3), Color(hex: 0x6FC9BE)]),
                    startPoint: .zero,
                    endPoint: CGPoint(x: 0, y: h)
                )
            )

            // faint decorative bubbles
            for (bx, by, r) in [(0.16, 0.10, 9.0), (0.26, 0.18, 5.0), (0.85, 0.12, 7.0), (0.76, 0.22, 4.0)] {
                let rect = CGRect(x: w * bx - r, y: h * by - r, width: r * 2, height: r * 2)
                ctx.stroke(Path(ellipseIn: rect), with: .color(.white.opacity(0.35)), lineWidth: 1.5)
            }

            drawGround(ctx: ctx, w: w, h: h)
            drawCoral(ctx: ctx, w: w, h: h)
            drawFrog(ctx: ctx, center: CGPoint(x: w * 0.50, y: h * 0.34), scale: min(w / 340, h / 420))
        }
    }

    // MARK: ground / plants

    private func drawGround(ctx: GraphicsContext, w: CGFloat, h: CGFloat) {
        var mound = Path()
        mound.move(to: CGPoint(x: 0, y: h))
        mound.addLine(to: CGPoint(x: 0, y: h * 0.88))
        mound.addCurve(
            to: CGPoint(x: w * 0.5, y: h * 0.84),
            control1: CGPoint(x: w * 0.15, y: h * 0.82),
            control2: CGPoint(x: w * 0.35, y: h * 0.88)
        )
        mound.addCurve(
            to: CGPoint(x: w, y: h * 0.87),
            control1: CGPoint(x: w * 0.65, y: h * 0.80),
            control2: CGPoint(x: w * 0.85, y: h * 0.84)
        )
        mound.addLine(to: CGPoint(x: w, y: h))
        mound.closeSubpath()
        ctx.fill(
            mound,
            with: .linearGradient(
                Gradient(colors: [Color(hex: 0xCBD94A), Color(hex: 0x9DBE3A)]),
                startPoint: CGPoint(x: 0, y: h * 0.80),
                endPoint: CGPoint(x: 0, y: h)
            )
        )

        // leafy clumps
        for (lx, ly, lw, lh, rot, hex) in [
            (0.06, 0.88, 60.0, 26.0, -0.4, 0x4E8C2B),
            (0.22, 0.90, 70.0, 30.0, 0.2, 0x5E9C33),
            (0.55, 0.88, 64.0, 26.0, -0.15, 0x4E8C2B),
            (0.82, 0.89, 72.0, 30.0, 0.3, 0x5E9C33),
            (0.95, 0.92, 50.0, 24.0, -0.3, 0x447C24),
        ] as [(Double, Double, Double, Double, Double, UInt32)] {
            var leaf = ctx
            leaf.translateBy(x: w * lx, y: h * ly)
            leaf.rotate(by: .radians(rot))
            let rect = CGRect(x: -lw / 2, y: -lh / 2, width: lw, height: lh)
            leaf.fill(Path(ellipseIn: rect), with: .color(Color(hex: hex)))
        }

        // tiny flowers on the mound
        for (fx, fy) in [(0.14, 0.93), (0.38, 0.91), (0.68, 0.90), (0.88, 0.94)] {
            let c = CGPoint(x: w * fx, y: h * fy)
            for i in 0..<5 {
                let a = Double(i) / 5 * 2 * .pi
                let petal = CGRect(x: c.x + cos(a) * 4 - 2.4, y: c.y + sin(a) * 4 - 2.4, width: 4.8, height: 4.8)
                ctx.fill(Path(ellipseIn: petal), with: .color(.white.opacity(0.9)))
            }
            ctx.fill(
                Path(ellipseIn: CGRect(x: c.x - 2, y: c.y - 2, width: 4, height: 4)),
                with: .color(Color(hex: 0xF6C915))
            )
        }
    }

    private func drawCoral(ctx: GraphicsContext, w: CGFloat, h: CGFloat) {
        let baseX = w * 0.09
        let baseY = h * 0.92
        for (dx, topDx, topDy) in [(-4.0, -22.0, -60.0), (0.0, 2.0, -74.0), (6.0, 26.0, -52.0)] {
            var branch = Path()
            branch.move(to: CGPoint(x: baseX + dx, y: baseY))
            branch.addQuadCurve(
                to: CGPoint(x: baseX + topDx, y: baseY + topDy),
                control: CGPoint(x: baseX + dx + topDx * 0.2, y: baseY + topDy * 0.5)
            )
            ctx.stroke(branch, with: .color(Color(hex: 0xB5453C)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        }
    }

    // MARK: frog

    private func drawFrog(ctx: GraphicsContext, center: CGPoint, scale: CGFloat) {
        var f = ctx
        f.translateBy(x: center.x, y: center.y)
        f.scaleBy(x: scale, y: scale)

        let outline = Color(hex: 0x3E661F)

        // propeller beanie
        f.fill(
            Path(ellipseIn: CGRect(x: -28, y: -68, width: 56, height: 10)),
            with: .color(Color(hex: 0xD8DEE0))
        )
        f.fill(Path(ellipseIn: CGRect(x: -3.5, y: -70, width: 7, height: 7)), with: .color(Color(hex: 0xE4555B)))
        f.fill(Path(CGRect(x: -2, y: -63, width: 4, height: 9)), with: .color(Color(hex: 0x8A9296)))
        var cap = Path(ellipseIn: CGRect(x: -38, y: -57, width: 76, height: 34))
        f.fill(cap, with: .color(Color(hex: 0x8FB04D)))
        f.stroke(cap, with: .color(outline), lineWidth: 2.5)
        cap = Path(ellipseIn: CGRect(x: -20, y: -54, width: 18, height: 12))
        f.fill(cap, with: .color(.white.opacity(0.3)))

        // head
        let head = Path(ellipseIn: CGRect(x: -48, y: -44, width: 96, height: 86))
        f.fill(head, with: .color(Color(hex: 0x74A93F)))
        f.stroke(head, with: .color(outline), lineWidth: 3)

        // lighter face patch
        f.fill(
            Path(ellipseIn: CGRect(x: -34, y: -18, width: 68, height: 52)),
            with: .color(Color(hex: 0x9CC45F).opacity(0.8))
        )

        // laughing closed eyes  > <
        let eyeStroke = StrokeStyle(lineWidth: 3.6, lineCap: .round, lineJoin: .round)
        var leftEye = Path()
        leftEye.move(to: CGPoint(x: -29, y: -16))
        leftEye.addLine(to: CGPoint(x: -19, y: -10))
        leftEye.addLine(to: CGPoint(x: -29, y: -4))
        f.stroke(leftEye, with: .color(Color(hex: 0x274312)), style: eyeStroke)
        var rightEye = Path()
        rightEye.move(to: CGPoint(x: 29, y: -16))
        rightEye.addLine(to: CGPoint(x: 19, y: -10))
        rightEye.addLine(to: CGPoint(x: 29, y: -4))
        f.stroke(rightEye, with: .color(Color(hex: 0x274312)), style: eyeStroke)

        // blush
        f.fill(Path(ellipseIn: CGRect(x: -44, y: 2, width: 14, height: 9)), with: .color(Color(hex: 0xF08C8C).opacity(0.7)))
        f.fill(Path(ellipseIn: CGRect(x: 30, y: 2, width: 14, height: 9)), with: .color(Color(hex: 0xF08C8C).opacity(0.7)))

        // open laughing mouth
        var mouth = Path()
        mouth.addArc(center: CGPoint(x: -2, y: 10), radius: 21,
                     startAngle: .degrees(10), endAngle: .degrees(170), clockwise: false)
        mouth.closeSubpath()
        f.fill(mouth, with: .color(Color(hex: 0x8E3B22)))
        f.stroke(mouth, with: .color(outline), lineWidth: 2.5)
        var tongue = Path()
        tongue.addArc(center: CGPoint(x: -2, y: 22), radius: 9,
                      startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
        tongue.closeSubpath()
        f.fill(tongue, with: .color(Color(hex: 0xE2685B)))

        // megaphone (held toward upper right)
        var cone = Path()
        cone.move(to: CGPoint(x: 23, y: -2))
        cone.addLine(to: CGPoint(x: 29, y: 10))
        cone.addLine(to: CGPoint(x: 90, y: -4))
        cone.addLine(to: CGPoint(x: 74, y: -40))
        cone.closeSubpath()
        f.fill(cone, with: .color(Color(hex: 0xF5C411)))
        f.stroke(cone, with: .color(Color(hex: 0xA07C00)), lineWidth: 2.5)
        let bell = Path(ellipseIn: CGRect(x: 64, y: -41, width: 36, height: 36))
        f.fill(bell, with: .color(Color(hex: 0xE0A800)))
        f.stroke(bell, with: .color(Color(hex: 0xA07C00)), lineWidth: 2)
        f.fill(Path(ellipseIn: CGRect(x: 71, y: -34, width: 22, height: 22)), with: .color(Color(hex: 0x6B5500)))
        // mouthpiece
        f.fill(Path(ellipseIn: CGRect(x: 18, y: -2, width: 12, height: 12)), with: .color(Color(hex: 0xE0A800)))

        // hand gripping the megaphone
        let hand = Path(ellipseIn: CGRect(x: 24, y: 0, width: 16, height: 14))
        f.fill(hand, with: .color(Color(hex: 0x74A93F)))
        f.stroke(hand, with: .color(outline), lineWidth: 2)
    }
}
