import SwiftUI
import UIKit

/// Finds bundled files. Xcode puts them in the app itself; Swift Playground may nest them in a resource bundle.
enum Files {
    static func url(_ name: String, _ ext: String) -> URL? {
        if let url = Bundle.main.url(forResource: name, withExtension: ext) { return url }
        let nested: [URL] = Bundle.main.urls(forResourcesWithExtension: "bundle", subdirectory: nil) ?? []
        return nested.lazy.compactMap { Bundle(url: $0)?.url(forResource: name, withExtension: ext) }.first
    }

    private static let images = NSCache<NSString, UIImage>()

    static func image(_ name: String, _ ext: String) -> UIImage? {
        if let hit = images.object(forKey: name as NSString) { return hit }
        guard let url = url(name, ext), let image = UIImage(contentsOfFile: url.path) else { return nil }
        images.setObject(image, forKey: name as NSString)
        return image
    }
}

/// The theme's scene, dimmed where there's text to read, with a little life drifting over it.
struct Backdrop: View {
    var dim: Double
    @Environment(\.theme) private var theme

    var body: some View {
        GeometryReader { geo in
            ZStack {
                theme.background
                if let art = Files.image("\(theme.id)_bg", "jpg") {
                    Image(uiImage: art)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                }
                theme.ink.opacity(dim)
                Drift()
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Dust in the pub, warp streaks in space, sea glints, wisps in the manor, lava-lamp blobs, rain, sparks
/// off the fire and tyre smoke.
private struct Drift: View {
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15, paused: reduceMotion)) { timeline in
            Canvas { ctx, size in
                let t: Double = timeline.date.timeIntervalSinceReferenceDate
                let width: Double = Double(size.width)
                let height: Double = Double(size.height)
                for i in 0..<28 {
                    let k = Double(i)
                    let lane: Double = (k * 0.754).truncatingRemainder(dividingBy: 1) * width
                    let speed: Double = 0.01 + (k * 0.37).truncatingRemainder(dividingBy: 0.03)
                    let phase: Double = (t * speed + k * 0.618).truncatingRemainder(dividingBy: 1)
                    let sway: Double = sin(t * 0.6 + k) * 16
                    let twinkle: Double = 0.25 + 0.25 * sin(t * 2 + k * 3)
                    switch theme.id {
                    case "neon":
                        let y: Double = (t * speed * 14 + k * 0.618).truncatingRemainder(dividingBy: 1) * height
                        ctx.fill(Path(CGRect(x: lane, y: y, width: 2, height: 24)), with: .color(theme.mint.opacity(twinkle)))
                    case "pirate":
                        let y: Double = height * 0.72 + (k * 0.29).truncatingRemainder(dividingBy: 0.28) * height
                        ctx.fill(Path(ellipseIn: CGRect(x: lane + sway, y: y, width: 18, height: 2.5)), with: .color(theme.sun.opacity(twinkle)))
                    case "haunted":
                        let y: Double = height * (1 - phase)
                        ctx.fill(Path(ellipseIn: CGRect(x: lane + sway * 2, y: y, width: 9, height: 9)), with: .color(theme.mint.opacity(twinkle)))
                    case "spy":
                        let y: Double = height * (1 - phase)
                        let r: Double = 10 + (k * 0.43).truncatingRemainder(dividingBy: 1) * 22
                        let tint: Color = [theme.tomato, theme.sun, theme.sky][i % 3]
                        ctx.fill(Path(ellipseIn: CGRect(x: lane + sway * 2, y: y, width: r, height: r * 1.15)), with: .color(tint.opacity(twinkle * 0.7)))
                    case "brit":
                        let y: Double = (t * speed * 22 + k * 0.618).truncatingRemainder(dividingBy: 1) * height
                        ctx.fill(Path(CGRect(x: lane, y: y, width: 1.5, height: 20)), with: .color(theme.sky.opacity(0.3)))
                    case "braai":
                        let rise: Double = (t * speed * 4 + k * 0.618).truncatingRemainder(dividingBy: 1)
                        let glow: Double = (1 - rise) * (0.5 + twinkle)
                        let tint: Color = i % 2 == 0 ? theme.tomato : theme.sun
                        ctx.fill(Path(ellipseIn: CGRect(x: lane + sway * (1 + rise * 2), y: height * (1 - rise), width: 4, height: 4)), with: .color(tint.opacity(glow)))
                    case "bimmer":
                        let rise: Double = (t * speed * 2 + k * 0.618).truncatingRemainder(dividingBy: 1)
                        let r: Double = 30 + rise * 110
                        ctx.fill(Path(ellipseIn: CGRect(x: lane + sway * 3 - r / 2, y: height * (1 - rise * 0.5) - r / 2, width: r, height: r * 0.7)),
                                 with: .color(theme.cream.opacity(0.07 * (1 - rise))))
                    default:
                        let y: Double = height * (1 - phase)
                        ctx.fill(Path(ellipseIn: CGRect(x: lane + sway, y: y, width: 5, height: 5)), with: .color(theme.sun.opacity(twinkle)))
                    }
                }
            }
        }
    }
}

/// The big rubber-stamp word that lands on a memorable dart.
struct Stamp: View {
    let text: String
    @Environment(\.theme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = false

    var body: some View {
        Text(text)
            .titleFont(56, theme)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.5)
            .foregroundStyle(theme.sun)
            .shadow(color: theme.tomato, radius: 0, x: 4, y: 4)
            .padding(.horizontal, 28)
            .padding(.vertical, 18)
            .background(theme.ink.opacity(0.9), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(theme.tomato, lineWidth: 5))
            .padding(20)
            .rotationEffect(.degrees(-7))
            .scaleEffect(landed || reduceMotion ? 1 : 2.6)
            .opacity(landed || reduceMotion ? 1 : 0)
            .onAppear {
                withAnimation(.interpolatingSpring(stiffness: 260, damping: 14)) { landed = true }
            }
    }
}
