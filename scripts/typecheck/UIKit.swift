@_exported import SwiftUI
public class UIImage { public init?(contentsOfFile: String) {} }
extension Image { public init(uiImage: UIImage) { fatalError() } }
@MainActor public class UIApplication { public static let shared = UIApplication(); public var isIdleTimerDisabled = false }
@MainActor public class UIImpactFeedbackGenerator { public enum FeedbackStyle { case light, medium, heavy }; public init(style: FeedbackStyle) {}; public func impactOccurred() {} }
public enum UIKeyboardType: Int { case `default`, URL }
public struct TextInputAutocapitalization { public static var never: TextInputAutocapitalization { TextInputAutocapitalization() } }
@MainActor extension View {
    public func keyboardType(_ k: UIKeyboardType) -> _M { fatalError() }
    public func textInputAutocapitalization(_ a: TextInputAutocapitalization?) -> _M { fatalError() }
}
