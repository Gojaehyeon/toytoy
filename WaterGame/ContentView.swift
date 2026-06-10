import SwiftUI
import SpriteKit

struct ContentView: View {
    @State private var scene: TankScene = {
        let s = TankScene(size: CGSize(width: 340, height: 420))
        s.scaleMode = .resizeFill
        s.backgroundColor = .clear
        return s
    }()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // orange phone shell — the whole iPhone screen IS the toy
                LinearGradient(
                    colors: [Color(hex: 0xFC7A24), Color(hex: 0xF2611A), Color(hex: 0xE0540F)],
                    startPoint: .top, endPoint: .bottom
                )
                .ignoresSafeArea()

                // subtle side shading so the shell looks rounded
                HStack {
                    LinearGradient(colors: [.black.opacity(0.18), .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 26)
                    Spacer()
                    LinearGradient(colors: [.clear, .black.opacity(0.18)], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 26)
                }
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    titleBlock
                        .padding(.top, 6)
                        .frame(height: geo.size.height * 0.07)

                    tank
                        .frame(height: geo.size.height * 0.42)
                        .padding(.horizontal, 54)

                    controls
                        .frame(height: geo.size.height * 0.155)
                        .padding(.horizontal, 30)

                    keypad
                        .padding(.horizontal, 22)
                        .padding(.top, 2)
                        .padding(.bottom, 10)
                }
            }
        }
    }

    // MARK: title

    private var titleBlock: some View {
        VStack(spacing: -3) {
            Text("Funny")
                .font(.system(size: 14, weight: .semibold, design: .serif))
                .italic()
            Text("WaterGame")
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .kerning(1)
        }
        .foregroundStyle(Color(hex: 0xD14E0D))
        .shadow(color: .white.opacity(0.30), radius: 0, x: 0, y: 1)
        .shadow(color: .black.opacity(0.25), radius: 0, x: 0, y: -1)
    }

    // MARK: tank

    private var tank: some View {
        ZStack {
            // black bezel
            RoundedRectangle(cornerRadius: 26)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x2C2C2E), Color(hex: 0x0E0E10)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                )
                .shadow(color: .black.opacity(0.45), radius: 6, y: 4)

            // tank window
            ZStack {
                TankArtView()
                SpriteView(scene: scene, options: [.allowsTransparency])
                glassOverlay
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(13)

            bezelDecorations
        }
    }

    private var glassOverlay: some View {
        ZStack {
            // diagonal sheen
            LinearGradient(
                stops: [
                    .init(color: .white.opacity(0.30), location: 0),
                    .init(color: .white.opacity(0.06), location: 0.25),
                    .init(color: .clear, location: 0.45),
                ],
                startPoint: .topLeading, endPoint: .bottomTrailing
            )
            // inner edge shadow
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(.black.opacity(0.35), lineWidth: 3)
                .blur(radius: 2)
        }
        .allowsHitTesting(false)
    }

    private var bezelDecorations: some View {
        GeometryReader { g in
            let w = g.size.width
            let h = g.size.height
            ZStack {
                // corner screws
                ForEach(Array([(7.0, 7.0), (w - 7, 7.0), (7.0, h - 7), (w - 7, h - 7)].enumerated()), id: \.offset) { _, p in
                    Circle()
                        .fill(Color(hex: 0x4A4A4E))
                        .overlay(
                            Rectangle()
                                .fill(Color(hex: 0x1C1C1E))
                                .frame(width: 5, height: 1.2)
                                .rotationEffect(.degrees(40))
                        )
                        .overlay(Circle().stroke(.black.opacity(0.6), lineWidth: 0.8))
                        .frame(width: 8, height: 8)
                        .position(x: p.0, y: p.1)
                }
                // red marble at top center
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0xFF7A6E), Color(hex: 0xD8281C)],
                            center: .init(x: 0.35, y: 0.3), startRadius: 1, endRadius: 9
                        )
                    )
                    .frame(width: 13, height: 13)
                    .position(x: w / 2, y: 7)
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: controls

    private var controls: some View {
        HStack {
            JetButton { active in
                scene.leftJetActive = active
            }
            Spacer()
            DPad()
            Spacer()
            JetButton { active in
                scene.rightJetActive = active
            }
        }
    }

    // MARK: keypad

    private let keyRows: [[(String, String)]] = [
        [("1", "∞"), ("2", "ABC"), ("3", "DEF")],
        [("4", "GHI"), ("5", "JKL"), ("6", "MNO")],
        [("7", "PQRS"), ("8", "TUV"), ("9", "WXYZ")],
        [("✱", "+"), ("0", "☺"), ("#", "⇧♪")],
    ]

    private var keypad: some View {
        VStack(spacing: 7) {
            ForEach(0..<keyRows.count, id: \.self) { r in
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { c in
                        KeyCap(number: keyRows[r][c].0, letters: keyRows[r][c].1)
                    }
                }
            }
        }
    }
}

// MARK: - components

/// Yellow side button: press & hold to fire the water jet.
struct JetButton: View {
    let onChange: (Bool) -> Void
    @State private var pressed = false

    var body: some View {
        RoundedRectangle(cornerRadius: 11)
            .fill(
                LinearGradient(
                    colors: pressed
                        ? [Color(hex: 0xE09000), Color(hex: 0xC97F00)]
                        : [Color(hex: 0xFFC53D), Color(hex: 0xF59E00)],
                    startPoint: .top, endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 11)
                    .strokeBorder(Color(hex: 0xA86400).opacity(0.8), lineWidth: 1.5)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(.white.opacity(0.35), lineWidth: 1)
                    .padding(3)
                    .opacity(pressed ? 0 : 1)
            )
            .frame(width: 64, height: 48)
            .scaleEffect(pressed ? 0.93 : 1)
            .shadow(color: .black.opacity(0.35), radius: 2, y: pressed ? 0.5 : 2.5)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !pressed {
                            pressed = true
                            onChange(true)
                            haptic()
                        }
                    }
                    .onEnded { _ in
                        pressed = false
                        onChange(false)
                    }
            )
            .animation(.easeOut(duration: 0.08), value: pressed)
    }
}

/// Black D-pad: purely decorative, like on the real toy (haptic only).
struct DPad: View {
    @State private var pressed = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x3A3A3C), Color(hex: 0x101012)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .strokeBorder(.white.opacity(0.10), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.4), radius: 3, y: 2)

            Group {
                arrow("chevron.up", x: 0, y: -26)
                arrow("chevron.down", x: 0, y: 26)
                arrow("chevron.left", x: -26, y: 0)
                arrow("chevron.right", x: 26, y: 0)
            }
        }
        .frame(width: 88, height: 88)
        .scaleEffect(pressed ? 0.94 : 1)
        .animation(.easeOut(duration: 0.08), value: pressed)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !pressed {
                        pressed = true
                        haptic(.rigid)
                    }
                }
                .onEnded { _ in
                    pressed = false
                }
        )
    }

    private func arrow(_ name: String, x: CGFloat, y: CGFloat) -> some View {
        Image(systemName: name)
            .font(.system(size: 13, weight: .black))
            .foregroundStyle(Color(hex: 0x7A7A7E))
            .offset(x: x, y: y)
    }
}

/// Decorative keypad key (haptic only, like the real toy where keys do nothing).
struct KeyCap: View {
    let number: String
    let letters: String
    @State private var pressed = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(
                    LinearGradient(
                        colors: pressed
                            ? [Color(hex: 0x1A1A1C), Color(hex: 0x0A0A0C)]
                            : [Color(hex: 0x3C3C3F), Color(hex: 0x131315)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(.white.opacity(0.09), lineWidth: 1)
                )

            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(number)
                    .font(.system(size: 21, weight: .bold, design: .rounded))
                    .italic()
                Text(letters)
                    .font(.system(size: 9, weight: .semibold))
                    .opacity(0.9)
            }
            .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 46)
        .scaleEffect(pressed ? 0.95 : 1)
        .animation(.easeOut(duration: 0.06), value: pressed)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !pressed {
                        pressed = true
                        haptic(.light)
                    }
                }
                .onEnded { _ in pressed = false }
        )
    }
}

#Preview {
    ContentView()
}
