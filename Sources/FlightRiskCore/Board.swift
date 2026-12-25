import Foundation

/// One thrown dart. `number` is 0 (miss), 1...20 or 25 (bull); `multiplier` is 1...3.
public struct Dart: Codable, Equatable, Hashable, Sendable {
    public let number: Int
    public let multiplier: Int

    public init(_ number: Int, _ multiplier: Int = 1) {
        let valid = (1...20).contains(number) || number == 25
        self.number = valid ? number : 0
        self.multiplier = !valid ? 1 : min(max(multiplier, 1), number == 25 ? 2 : 3)
    }

    public static let miss = Dart(0)
    public static func single(_ n: Int) -> Dart { Dart(n, 1) }
    public static func double(_ n: Int) -> Dart { Dart(n, 2) }
    public static func treble(_ n: Int) -> Dart { Dart(n, 3) }
    public static let outerBull = Dart(25, 1)
    public static let bull = Dart(25, 2)

    public var score: Int { number * multiplier }
    public var isMiss: Bool { number == 0 }
    public var isDouble: Bool { multiplier == 2 }

    public var label: String {
        if number == 0 { return "MISS" }
        if number == 25 { return multiplier == 2 ? "BULL" : "25" }
        return ["", "", "D", "T"][multiplier] + String(number)
    }
}

/// Board geometry, shared by drawing and hit testing. Radius 1 is the outer edge of the double ring.
/// The bull, treble and double are deliberately fatter than on a real board so a thumb can hit them.
public enum Board {
    public static let order = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
    public static let bullRadius = 0.08
    public static let outerBullRadius = 0.18
    public static let trebleInner = 0.51
    public static let trebleOuter = 0.66
    public static let doubleInner = 0.85
    public static let doubleOuter = 1.0

    /// `x` grows rightwards and `y` downwards (screen coordinates), both relative to the centre.
    public static func dart(x: Double, y: Double) -> Dart {
        let r = (x * x + y * y).squareRoot()
        if r > doubleOuter { return .miss }
        if r <= bullRadius { return .bull }
        if r <= outerBullRadius { return .outerBull }
        var degrees = atan2(x, -y) * 180 / .pi      // clockwise from 12 o'clock
        if degrees < 0 { degrees += 360 }
        let n = order[Int((degrees + 9) / 18) % 20]
        if r > trebleInner && r <= trebleOuter { return .treble(n) }
        if r > doubleInner { return .double(n) }
        return .single(n)
    }

    /// The middle of a bed, for showing a dart that was typed in instead of tapped. Same axes as `dart(x:y:)`.
    public static func point(for d: Dart) -> (x: Double, y: Double) {
        if d.number == 25 { return d.multiplier == 2 ? (0, 0) : (0.13, 0) }
        guard let i = order.firstIndex(of: d.number) else { return (0.78, 0.78) }   // a miss: off in the corner
        let r = d.multiplier == 3 ? (trebleInner + trebleOuter) / 2
            : d.multiplier == 2 ? (doubleInner + doubleOuter) / 2 : (trebleOuter + doubleInner) / 2
        let a = Double(i) * .pi / 10
        return (r * sin(a), -r * cos(a))
    }
}
