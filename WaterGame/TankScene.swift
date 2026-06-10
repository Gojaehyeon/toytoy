import SpriteKit
import UIKit
import CoreMotion

extension Notification.Name {
    static let deviceDidShake = Notification.Name("deviceDidShake")
}

/// SpriteKit scene that simulates the water tank: rings sink in water,
/// pressing the side buttons fires a water jet that blows them up toward the pegs.
final class TankScene: SKScene {
    var leftJetActive = false {
        didSet { if leftJetActive && !oldValue { kick(origin: leftNozzle, tilt: 0.22) } }
    }
    var rightJetActive = false {
        didSet { if rightJetActive && !oldValue { kick(origin: rightNozzle, tilt: -0.22) } }
    }

    private var rings: [SKNode] = []
    private var pegs: [(x: CGFloat, topY: CGFloat)] = []
    private var builtSize: CGSize = .zero
    private var lastAmbientBubble: TimeInterval = 0
    private var lastUpdateTime: TimeInterval = 0
    private var frameCount = 0
    private let motion = CMMotionManager()

    private var leftNozzle: CGPoint { CGPoint(x: size.width * 0.16, y: 4) }
    private var rightNozzle: CGPoint { CGPoint(x: size.width * 0.84, y: 4) }

    private let ringColors: [UIColor] = [
        UIColor(hex: 0xFF7318), // orange
        UIColor(hex: 0x2E6BE6), // blue
        UIColor(hex: 0x6FD41F), // green
        UIColor(hex: 0xFF4FA0), // pink
        UIColor(hex: 0x1B8FE0), // light blue
        UIColor(hex: 0xFF9A12), // amber
        UIColor(hex: 0xE8362C), // red
        UIColor(hex: 0x18C2A8), // teal
        UIColor(hex: 0x9B59E8), // purple
        UIColor(hex: 0xB8D81E), // lime
    ]

    override func didMove(to view: SKView) {
        backgroundColor = .clear
        rebuildIfNeeded()

        if motion.isDeviceMotionAvailable {
            motion.deviceMotionUpdateInterval = 1.0 / 60
            motion.startDeviceMotionUpdates()
        }
        // simulator shake gesture (and a backup on device)
        NotificationCenter.default.addObserver(
            self, selector: #selector(handleShakeGesture), name: .deviceDidShake, object: nil
        )
    }

    deinit {
        motion.stopDeviceMotionUpdates()
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func handleShakeGesture() {
        splash(strength: 1.0)
    }

    /// Slosh the water: jolt every ring and let out a burst of bubbles.
    private func splash(strength: CGFloat) {
        for ring in rings {
            guard let body = ring.physicsBody else { continue }
            body.isResting = false
            body.velocity = CGVector(
                dx: body.velocity.dx + CGFloat.random(in: -170...170) * strength,
                dy: body.velocity.dy + CGFloat.random(in: 60...280) * strength
            )
            body.angularVelocity += CGFloat.random(in: -3...3) * strength
        }
        for _ in 0..<14 {
            spawnBubble(
                at: CGPoint(x: CGFloat.random(in: 10...(size.width - 10)),
                            y: CGFloat.random(in: 8...size.height * 0.5)),
                speed: CGFloat.random(in: 90...220),
                radius: CGFloat.random(in: 1.5...4),
                driftX: CGFloat.random(in: -30...30)
            )
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        rebuildIfNeeded()
    }

    /// (Re)builds the tank whenever the view size actually changes — the scene is
    /// created before SpriteView lays out, so walls/pegs must follow the real size.
    private func rebuildIfNeeded() {
        guard size.width > 10, size.height > 10 else { return }
        guard abs(size.width - builtSize.width) > 1 || abs(size.height - builtSize.height) > 1 else { return }
        builtSize = size

        removeAllChildren()
        rings.removeAll()
        pegs.removeAll()

        physicsWorld.gravity = CGVector(dx: 0, dy: -1.9)

        let bounds = CGRect(x: 1, y: 1, width: size.width - 2, height: size.height - 2)
        let edge = SKPhysicsBody(edgeLoopFrom: bounds)
        edge.friction = 0.15
        edge.restitution = 0.35
        physicsBody = edge

        addPeg(atX: size.width * 0.34)
        addPeg(atX: size.width * 0.63)
        spawnRings()

        // verification hook: `--autoshake` splashes the tank shortly after launch
        if ProcessInfo.processInfo.arguments.contains("--autoshake") {
            run(.sequence([
                .wait(forDuration: 1.5),
                .run { [weak self] in self?.splash(strength: 1.0) },
            ]))
        }

        // verification hook: drop two rings right above the pegs to check threading
        if ProcessInfo.processInfo.arguments.contains("--droptest"), pegs.count >= 2, rings.count >= 2 {
            rings[0].position = CGPoint(x: pegs[0].x + 10, y: pegs[0].topY + 70)
            rings[0].physicsBody?.velocity = .zero
            rings[1].position = CGPoint(x: pegs[1].x - 12, y: pegs[1].topY + 90)
            rings[1].physicsBody?.velocity = .zero
        }

        // verification hook: `simctl launch booted com.go.watergame --autojet`
        if ProcessInfo.processInfo.arguments.contains("--autojet") {
            run(.sequence([
                .wait(forDuration: 1.0),
                .run { [weak self] in self?.leftJetActive = true; self?.rightJetActive = true },
                .wait(forDuration: 2.5),
                .run { [weak self] in self?.leftJetActive = false; self?.rightJetActive = false },
            ]))
        }
    }

    // MARK: - Pegs

    private func addPeg(atX x: CGFloat) {
        let rodHeight = size.height * 0.30
        let rodWidth: CGFloat = 7
        pegs.append((x: x, topY: rodHeight))

        let peg = SKNode()
        peg.position = CGPoint(x: x, y: 0)
        peg.zPosition = 5

        // base mound (trapezoid)
        let base = SKShapeNode(path: {
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -18, y: 0))
            p.addLine(to: CGPoint(x: 18, y: 0))
            p.addLine(to: CGPoint(x: 9, y: 17))
            p.addLine(to: CGPoint(x: -9, y: 17))
            p.closeSubpath()
            return p
        }())
        base.fillColor = UIColor(hex: 0xC72B96)
        base.strokeColor = UIColor(hex: 0x8F1E6C)
        base.lineWidth = 1.5
        peg.addChild(base)

        // rod
        let rod = SKShapeNode(path: CGPath(
            roundedRect: CGRect(x: -rodWidth / 2, y: 0, width: rodWidth, height: rodHeight),
            cornerWidth: rodWidth / 2, cornerHeight: rodWidth / 2, transform: nil
        ))
        rod.fillColor = UIColor(hex: 0xE03FAE)
        rod.strokeColor = UIColor(hex: 0xA42880)
        rod.lineWidth = 1.5
        peg.addChild(rod)

        // highlight stripe on the rod
        let stripe = SKShapeNode(path: CGPath(
            roundedRect: CGRect(x: -rodWidth / 2 + 1.5, y: 4, width: 2.2, height: rodHeight - 10),
            cornerWidth: 1.1, cornerHeight: 1.1, transform: nil
        ))
        stripe.fillColor = UIColor.white.withAlphaComponent(0.45)
        stripe.strokeColor = .clear
        peg.addChild(stripe)

        let body = SKPhysicsBody(bodies: [
            // slightly shorter rect + round tip so rings slide off the top into the hole
            SKPhysicsBody(rectangleOf: CGSize(width: rodWidth, height: rodHeight - rodWidth / 2),
                          center: CGPoint(x: 0, y: (rodHeight - rodWidth / 2) / 2)),
            SKPhysicsBody(circleOfRadius: rodWidth / 2,
                          center: CGPoint(x: 0, y: rodHeight - rodWidth / 2)),
            SKPhysicsBody(rectangleOf: CGSize(width: 32, height: 15),
                          center: CGPoint(x: 0, y: 8)),
        ])
        body.isDynamic = false
        body.friction = 0.1
        body.restitution = 0.1
        peg.physicsBody = body

        addChild(peg)
    }

    // MARK: - Rings

    private func spawnRings() {
        for (i, color) in ringColors.enumerated() {
            let ring = makeRing(color: color)
            let x = size.width * (0.10 + 0.80 * CGFloat(i) / CGFloat(ringColors.count - 1))
            ring.position = CGPoint(x: x, y: CGFloat.random(in: 26...110))
            ring.zRotation = CGFloat.random(in: -0.8...0.8)
            addChild(ring)
            rings.append(ring)
        }
    }

    /// A ring is a 3D torus seen edge-on: physically a rigid "dumbbell" of two
    /// tube cross-sections with the open hole between them, so a peg can pass
    /// through and the ring threads and stacks like the real toy.
    private func makeRing(color: UIColor) -> SKNode {
        let holeRadius: CGFloat = 8.5  // rod is 7pt wide
        let tube: CGFloat = 5

        let sprite = SKSpriteNode(texture: Self.ringTexture(color: color, holeRadius: holeRadius, tube: tube))
        sprite.zPosition = 10

        let ballOffset = holeRadius + tube
        let body = SKPhysicsBody(bodies: [
            SKPhysicsBody(circleOfRadius: tube, center: CGPoint(x: -ballOffset, y: 0)),
            SKPhysicsBody(circleOfRadius: tube, center: CGPoint(x: ballOffset, y: 0)),
        ])
        body.mass = 0.012
        body.linearDamping = 1.25  // water drag
        body.angularDamping = 1.4
        body.friction = 0.15
        body.restitution = 0.25
        sprite.physicsBody = body
        return sprite
    }

    /// Flattened donut (torus in slight perspective).
    private static func ringTexture(color: UIColor, holeRadius: CGFloat, tube: CGFloat) -> SKTexture {
        let w = (holeRadius + 2 * tube) * 2 + 2
        let h = tube * 2 + 7
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: w, height: h))
        let image = renderer.image { ctx in
            let outerRect = CGRect(x: 1, y: 1, width: w - 2, height: h - 2)
            let holeRect = CGRect(x: w / 2 - holeRadius, y: h / 2 - h * 0.21,
                                  width: holeRadius * 2, height: h * 0.42)

            let torus = UIBezierPath(ovalIn: outerRect)
            torus.append(UIBezierPath(ovalIn: holeRect).reversing())
            color.setFill()
            torus.fill()

            // rims
            let rim = UIBezierPath(ovalIn: outerRect.insetBy(dx: 0.75, dy: 0.75))
            rim.lineWidth = 1.5
            color.darker(0.35).setStroke()
            rim.stroke()
            let holeRim = UIBezierPath(ovalIn: holeRect)
            holeRim.lineWidth = 1.3
            color.darker(0.45).setStroke()
            holeRim.stroke()

            // glossy highlight along the top edge
            ctx.cgContext.saveGState()
            ctx.cgContext.clip(to: CGRect(x: 0, y: 0, width: w, height: h * 0.45))
            let highlight = UIBezierPath(ovalIn: outerRect.insetBy(dx: 3, dy: 2))
            highlight.lineWidth = 2
            UIColor.white.withAlphaComponent(0.55).setStroke()
            highlight.stroke()
            ctx.cgContext.restoreGState()
        }
        return SKTexture(image: image)
    }

    func resetRings() {
        for ring in rings {
            ring.position = CGPoint(
                x: CGFloat.random(in: size.width * 0.1...size.width * 0.9),
                y: CGFloat.random(in: 30...90)
            )
            ring.zRotation = CGFloat.random(in: -0.9...0.9)
            ring.physicsBody?.velocity = .zero
            ring.physicsBody?.angularVelocity = 0
        }
    }

    // MARK: - Jets

    override func update(_ currentTime: TimeInterval) {
        let dt = lastUpdateTime > 0 ? min(currentTime - lastUpdateTime, 1.0 / 30) : 1.0 / 60
        lastUpdateTime = currentTime
        frameCount += 1

        // device motion: tilting rolls the water, shaking sloshes the rings
        if let m = motion.deviceMotion {
            physicsWorld.gravity = CGVector(dx: m.gravity.x * 1.9, dy: m.gravity.y * 1.9)

            let a = m.userAcceleration
            let mag = sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
            if mag > 0.15 {
                for ring in rings {
                    guard let body = ring.physicsBody else { continue }
                    body.isResting = false
                    body.velocity = CGVector(
                        dx: body.velocity.dx + CGFloat(a.x) * 3200 * CGFloat(dt)
                            + CGFloat.random(in: -1...1) * CGFloat(abs(a.z)) * 900 * CGFloat(dt),
                        dy: body.velocity.dy + CGFloat(a.y) * 3200 * CGFloat(dt)
                            + CGFloat(abs(a.z)) * 1400 * CGFloat(dt)
                    )
                }
                if frameCount % 4 == 0 {
                    spawnBubble(
                        at: CGPoint(x: CGFloat.random(in: 10...(size.width - 10)), y: 8),
                        speed: CGFloat.random(in: 90...200),
                        radius: CGFloat.random(in: 1.5...3.5),
                        driftX: CGFloat.random(in: -25...25)
                    )
                }
            }
        }

        if leftJetActive {
            fireJet(origin: leftNozzle, tilt: 0.22, dt: dt)
        }
        if rightJetActive {
            fireJet(origin: rightNozzle, tilt: -0.22, dt: dt)
        }
        guideFallingRingsOntoPegs()
        if currentTime - lastAmbientBubble > 1.6 {
            lastAmbientBubble = currentTime
            spawnBubble(
                at: CGPoint(x: CGFloat.random(in: 20...(size.width - 20)), y: 10),
                speed: 30, radius: CGFloat.random(in: 1.5...3), driftX: 0
            )
        }
    }

    /// Rings inside the jet cone above `origin`; wider near the top so the
    /// stream feels like spreading water.
    private func ringsInCone(origin: CGPoint, tilt: CGFloat) -> [(SKNode, SKPhysicsBody, CGFloat)] {
        let range = size.height * 1.05
        var hit: [(SKNode, SKPhysicsBody, CGFloat)] = []
        for ring in rings {
            guard let body = ring.physicsBody else { continue }
            let dy = ring.position.y - origin.y
            guard dy > -24 else { continue }
            let axisX = origin.x + tilt * dy
            let spread = 36 + dy * 0.5
            guard abs(ring.position.x - axisX) < spread else { continue }
            let dist = hypot(ring.position.x - origin.x, dy)
            guard dist < range else { continue }
            hit.append((ring, body, max(0, 1 - dist / range)))
        }
        return hit
    }

    /// In the real toy the rings are 3D tori, so they funnel onto a peg from
    /// almost any angle. In 2D the hole has to line up exactly, which almost
    /// never happens — so we mimic the 3D behavior: a ring drifting down near
    /// a peg tip gets gently pulled toward the peg axis so it threads on.
    private func guideFallingRingsOntoPegs() {
        for ring in rings {
            guard let body = ring.physicsBody, body.velocity.dy < 40 else { continue }
            for peg in pegs {
                let dx = peg.x - ring.position.x
                let dy = ring.position.y - peg.topY
                guard abs(dx) < 22, dy > -8, dy < 44 else { continue }
                body.velocity = CGVector(
                    dx: body.velocity.dx * 0.88 + dx * 3.5,
                    dy: body.velocity.dy
                )
                // level the ring so its hole lines up with the rod
                let twist = sin(2 * ring.zRotation)
                body.angularVelocity = body.angularVelocity * 0.85 - twist * 2.5
                break
            }
        }
    }

    /// One-shot pop when the button is first pressed, so even a quick tap
    /// flicks nearby rings — and wakes resting bodies.
    private func kick(origin: CGPoint, tilt: CGFloat) {
        for (_, body, falloff) in ringsInCone(origin: origin, tilt: tilt) {
            body.isResting = false
            let pop = 150 * pow(falloff, 1.1)
            body.velocity = CGVector(
                dx: body.velocity.dx + tilt * 0.5 * pop,
                dy: body.velocity.dy + pop
            )
            body.angularVelocity += CGFloat.random(in: -0.8...0.8)
        }
    }

    /// Continuous stream while a button is held. Drives velocity directly
    /// (points/sec) so the push is independent of force-unit/mass quirks.
    private func fireJet(origin: CGPoint, tilt: CGFloat, dt: TimeInterval) {
        for (_, body, falloff) in ringsInCone(origin: origin, tilt: tilt) {
            body.isResting = false
            let boost = 1650 * pow(falloff, 1.2) * CGFloat(dt)
            let dy = min(body.velocity.dy + boost, 500)
            let dx = body.velocity.dx + (tilt * 0.5 + CGFloat.random(in: -0.2...0.2)) * boost
            body.velocity = CGVector(dx: dx, dy: dy)
            body.angularVelocity += CGFloat.random(in: -0.05...0.05)
        }

        for _ in 0..<2 {
            spawnBubble(
                at: CGPoint(x: origin.x + CGFloat.random(in: -7...7), y: origin.y),
                speed: CGFloat.random(in: 150...260),
                radius: CGFloat.random(in: 1.5...4),
                driftX: tilt * 70 + CGFloat.random(in: -28...28)
            )
        }
    }

    private func spawnBubble(at point: CGPoint, speed: CGFloat, radius: CGFloat, driftX: CGFloat) {
        let bubble = SKShapeNode(circleOfRadius: radius)
        bubble.strokeColor = UIColor.white.withAlphaComponent(0.7)
        bubble.lineWidth = 1
        bubble.fillColor = UIColor.white.withAlphaComponent(0.15)
        bubble.position = point
        bubble.zPosition = 20
        addChild(bubble)

        let travel = size.height - point.y - 4
        let duration = TimeInterval(travel / speed)
        let move = SKAction.moveBy(x: driftX, y: travel, duration: duration)
        move.timingMode = .easeOut
        let fade = SKAction.sequence([
            .wait(forDuration: duration * 0.6),
            .fadeOut(withDuration: duration * 0.4),
        ])
        bubble.run(.sequence([.group([move, fade]), .removeFromParent()]))
    }
}
