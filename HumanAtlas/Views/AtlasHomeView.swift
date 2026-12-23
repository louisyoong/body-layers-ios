import SwiftUI
import UIKit

/// An atlas that opens from the honeycomb.
enum AtlasDestination: Hashable {
    case human, whales, birds, dogs, cats, horses
}

/// Top-bar back button in every atlas that returns to the Discover honeycomb. The tab
/// bar is hidden inside an atlas, so this is the way out.
struct AtlasBackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.backward")
                .font(.title3.weight(.semibold))
                .frame(width: 32, height: 32)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Back to Discover")
    }
}

/// One bubble in the honeycomb: a live atlas, or a "Soon" placeholder for one to come.
struct HoneycombCell: Identifiable {
    enum Icon {
        case symbol(String)
        /// A picture of the atlas's model that fills the whole bubble.
        case image(String)
    }

    let title: String
    let icon: Icon
    var destination: AtlasDestination?
    var colors: [String] = []
    /// Axial hex coordinates; (0, 0) is the center of the honeycomb.
    var q = 0
    var r = 0

    var id: String { title }
}

/// The "Discover" tab: every atlas as a bubble in an Apple Watch–style honeycomb. It pans
/// freely in both directions, and bubbles shrink and drift inward as they near the
/// screen edges (the fish-eye effect), so the ones in the middle read largest.
struct AtlasHomeView: View {
    let onOpen: (AtlasDestination) -> Void
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Bubble size: about a third of the screen's narrow side, so the honeycomb fills
    /// the page on every device.
    private func diameter(for size: CGSize) -> CGFloat {
        min(max(min(size.width, size.height) * 0.3, 110), 180)
    }

    /// Center-to-center distance between neighbouring bubbles.
    private func pitch(for diameter: CGFloat) -> CGFloat { diameter * 1.1 }

    private var theme: AppTheme { AppTheme(colorScheme: colorScheme) }

    private static let cells: [HoneycombCell] = {
        let live: [HoneycombCell] = [
            // Images are renders of each atlas's own model (the human one is the app logo).
            HoneycombCell(title: "Human", icon: .image("AppLogo"), destination: .human, colors: ["#3fd8e8", "#1667ad"]),
            HoneycombCell(title: "Whales", icon: .image("AtlasWhales"), destination: .whales, colors: ["#3a9cc0", "#11365f"]),
            HoneycombCell(title: "Birds", icon: .image("AtlasBirds"), destination: .birds, colors: ["#ffb65e", "#d9506f"]),
            HoneycombCell(title: "Dogs", icon: .image("AtlasDogs"), destination: .dogs, colors: ["#f0a04b", "#8a4a22"]),
            HoneycombCell(title: "Cats", icon: .image("AtlasCats"), destination: .cats, colors: ["#b9aa98", "#4b4242"]),
            HoneycombCell(title: "Horses", icon: .image("AtlasHorses"), destination: .horses, colors: ["#d9783a", "#5a2a1c"]),
        ]
        let soon: [HoneycombCell] = [
            ("Fish", "fish.fill"),
            ("Rabbits", "hare.fill"), ("Turtles", "tortoise.fill"), ("Lizards", "lizard.fill"), ("Insects", "ant.fill"),
            ("Beetles", "ladybug.fill"), ("Microbes", "microbe.fill"), ("Plants", "leaf.fill"), ("Trees", "tree.fill"),
            ("Coral reef", "water.waves"), ("Fossils", "fossil.shell.fill"), ("Crops", "carrot.fill"), ("Bears", "teddybear.fill"),
        ].map { HoneycombCell(title: $0.0, icon: .symbol($0.1)) }

        // Human in the middle with the other live atlases around it: Whales and Birds
        // above, Dogs and Cats below, Horses on the left, placeholders beyond.
        // Ring 1 runs lower-left, lower-right, right, upper-right, upper-left, left.
        let ordered = [live[0], live[3], live[4], soon[0], live[2], live[1], live[5]] + soon[1...]
        let coordinates = [(0, 0)] + hexRing(1) + hexRing(2)
        return zip(ordered, coordinates).map { cell, qr in
            var cell = cell
            (cell.q, cell.r) = qr
            return cell
        }
    }()

    /// Axial coordinates of the hexagonal ring `radius` steps out from the center.
    private static func hexRing(_ radius: Int) -> [(Int, Int)] {
        let directions = [(1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)]
        var hex = (-radius, radius)
        var ring: [(Int, Int)] = []
        for direction in directions {
            for _ in 0..<radius {
                ring.append(hex)
                hex = (hex.0 + direction.0, hex.1 + direction.1)
            }
        }
        return ring
    }

    private func position(of cell: HoneycombCell, pitch: CGFloat) -> CGPoint {
        CGPoint(
            x: pitch * (CGFloat(cell.q) + CGFloat(cell.r) / 2),
            y: pitch * sqrt(3) / 2 * CGFloat(cell.r)
        )
    }

    var body: some View {
        GeometryReader { geo in
            let diameter = diameter(for: geo.size)
            let pitch = pitch(for: diameter)
            let points = Self.cells.map { position(of: $0, pitch: pitch) }
            let spanX = 2 * (points.map { abs($0.x) }.max() ?? 0)
            let spanY = 2 * (points.map { abs($0.y) }.max() ?? 0)
            // Pad by the viewport so every bubble, even the outermost, can be scrolled
            // to the center of the screen.
            let canvas = CGSize(width: geo.size.width + spanX, height: geo.size.height + spanY)

            ScrollView([.horizontal, .vertical], showsIndicators: false) {
                ZStack {
                    ForEach(Self.cells) { cell in
                        let point = position(of: cell, pitch: pitch)
                        HoneycombBubble(cell: cell, diameter: diameter, isDark: theme.isDark) {
                            if let destination = cell.destination { onOpen(destination) }
                        }
                        .fisheye(diameter: diameter, enabled: !reduceMotion)
                        .position(x: canvas.width / 2 + point.x, y: canvas.height / 2 + point.y)
                    }
                }
                .frame(width: canvas.width, height: canvas.height)
            }
            .defaultScrollAnchor(.center)
        }
        .background(background.ignoresSafeArea())
        .overlay(alignment: .topLeading) { header }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("BODY LAYERS")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.cyan)
            Text("Choose an atlas")
                .font(.title2.weight(.bold))
                .foregroundStyle(theme.primaryText)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .allowsHitTesting(false)
    }

    private var background: some View {
        let colors: [Color] = theme.isDark
            ? [Color(UIColor(hex: "#16344a")), Color(UIColor(hex: "#060d18"))]
            : [Color(UIColor(hex: "#ffffff")), Color(UIColor(hex: "#dde5ec"))]
        return RadialGradient(colors: colors, center: .center, startRadius: 40, endRadius: 520)
    }
}

/// A round atlas bubble with its icon and name.
private struct HoneycombBubble: View {
    let cell: HoneycombCell
    let diameter: CGFloat
    let isDark: Bool
    let action: () -> Void

    private var isLive: Bool { cell.destination != nil }

    private var gradient: LinearGradient {
        let hexes = isLive ? cell.colors : (isDark ? ["#3a4859", "#1d2632"] : ["#b9c6d3", "#8797a8"])
        return LinearGradient(colors: hexes.map { Color(UIColor(hex: $0)) }, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var body: some View {
        Button(action: action) {
            Group {
                if case .image(let name) = cell.icon {
                    pictureBubble(name)
                } else {
                    symbolBubble
                }
            }
            .frame(width: diameter, height: diameter)
            .shadow(color: .black.opacity(isLive ? 0.35 : 0.15), radius: isLive ? 8 : 3, y: 3)
        }
        .buttonStyle(BubblePressStyle())
        .disabled(!isLive)
        .accessibilityLabel(isLive ? cell.title : "\(cell.title), coming soon")
    }

    /// The model picture fills the circle, with the name over a dark fade at the bottom
    /// and a rim in the atlas's colors.
    private func pictureBubble(_ name: String) -> some View {
        ZStack(alignment: .bottom) {
            Image(name)
                .resizable()
                .scaledToFill()
                .frame(width: diameter, height: diameter)
            LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom)
            Text(cell.title)
                .font(.system(size: diameter * 0.125, weight: .bold))
                .foregroundStyle(.white)
                .padding(.bottom, diameter * 0.12)
        }
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(gradient, lineWidth: 2.5))
    }

    private var symbolBubble: some View {
            ZStack {
                Circle().fill(gradient)
                Circle().strokeBorder(.white.opacity(isLive ? 0.28 : 0.12), lineWidth: 1)
                VStack(spacing: 3) {
                    icon
                        .frame(width: diameter * 0.4, height: diameter * 0.34)
                    Text(cell.title)
                        .font(.system(size: diameter * 0.125, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    if !isLive {
                        Text("SOON")
                            .font(.system(size: diameter * 0.08, weight: .heavy))
                            .opacity(0.75)
                    }
                }
                .foregroundStyle(.white.opacity(isLive ? 1 : 0.75))
                .padding(10)
            }
    }

    @ViewBuilder
    private var icon: some View {
        switch cell.icon {
        case .symbol(let name):
            Image(systemName: name)
                .resizable()
                .scaledToFit()
                .fontWeight(.semibold)
        case .image(let name):
            Image(name)
                .resizable()
                .scaledToFit()
        }
    }
}

private struct BubblePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

private extension View {
    /// Shrinks the view and pulls it toward the middle of the enclosing scroll view the
    /// closer it gets to the visible edges, like the Apple Watch app grid.
    func fisheye(diameter: CGFloat, enabled: Bool) -> some View {
        visualEffect { content, proxy in
            let effect = fisheyeEffect(proxy: proxy, diameter: diameter, enabled: enabled)
            return content
                .scaleEffect(effect.scale)
                .offset(effect.offset)
                .opacity(effect.opacity)
        }
    }
}

private func fisheyeEffect(proxy: GeometryProxy, diameter: CGFloat, enabled: Bool) -> (scale: CGFloat, offset: CGSize, opacity: Double) {
    guard enabled, let viewport = proxy.bounds(of: .scrollView) else { return (1, .zero, 1) }
    // The visible area, in the bubble's own coordinates, relative to the bubble's center.
    let dx = proxy.size.width / 2 - viewport.midX
    let dy = proxy.size.height / 2 - viewport.midY
    let rx = max(viewport.width / 2 - diameter * 0.25, 1)
    let ry = max(viewport.height / 2 - diameter * 0.25, 1)
    // 0 at the center of the screen, 1 at the visible edge (elliptical, so tall phones
    // keep full-size bubbles further up and down).
    let distance = sqrt(pow(dx / rx, 2) + pow(dy / ry, 2))
    let t = min(max((distance - 0.5) / (1.15 - 0.5), 0), 1)
    let eased = t * t * (3 - 2 * t)
    let scale = 1 - 0.8 * eased
    let length = max(sqrt(dx * dx + dy * dy), 0.001)
    let pull = (1 - scale) * diameter * 0.5
    return (scale, CGSize(width: -dx / length * pull, height: -dy / length * pull), 1 - 0.7 * eased)
}

#Preview {
    AtlasHomeView { _ in }
        .preferredColorScheme(.dark)
}
