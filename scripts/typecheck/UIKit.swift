@_exported import SwiftUI
public class UIImage { public init?(contentsOfFile: String) {} }
public class UIFont { public class func fontNames(forFamilyName: String) -> [String] { [] } }
extension Image { public init(uiImage: UIImage) { fatalError() } }
@MainActor public class UIApplication { public static let shared = UIApplication(); public var isIdleTimerDisabled = false }
@MainActor public class UIImpactFeedbackGenerator { public enum FeedbackStyle { case light, medium, heavy }; public init(style: FeedbackStyle) {}; public func impactOccurred() {} }
