/// Finds finishing routes by search, so it is always right for the number of darts left.
public enum Checkout {
    private static let doublesFirst: [Dart] =
        [20, 16, 18, 12, 10, 8, 14, 4, 2, 6, 1, 3, 5, 7, 9, 11, 13, 15, 17, 19].map(Dart.double) + [.bull]
    private static let setup: [Dart] =
        (1...20).reversed().map(Dart.treble) + (1...20).reversed().map(Dart.single) + [.outerBull, .bull]
        + (1...20).reversed().map(Dart.double)

    private static let singles = (1...20).map(Dart.single)
    private static let trebles = (1...20).map(Dart.treble)

    public static func route(_ score: Int, darts: Int, doubleOut: Bool) -> [Dart]? {
        guard score > 0, darts > 0, score <= 60 * darts else { return nil }
        // Single-out finishes prefer the easiest dart, a plain single.
        let finals = doubleOut ? doublesFirst
            : (1...20).map(Dart.single) + [.outerBull] + doublesFirst + (1...20).reversed().map(Dart.treble)
        for count in 1...min(darts, 3) {
            if let r = search(score, count, finals) { return r }
        }
        return nil
    }

    private static func search(_ score: Int, _ count: Int, _ finals: [Dart]) -> [Dart]? {
        if count == 1 { return finals.first { $0.score == score }.map { [$0] } }
        if count == 2 {
            // The way people play it: an easy single, or else a treble, that leaves the friendliest double.
            for (first, last) in [(singles, finals.filter { $0 != .bull }), (trebles, finals)] {
                for end in last {
                    if let d = first.first(where: { $0.score == score - end.score }) { return [d, end] }
                }
            }
        }
        for d in setup where d.score < score {
            if let rest = search(score - d.score, count - 1, finals) { return [d] + rest }
        }
        return nil
    }
}
