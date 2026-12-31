// Declarations only: enough of SwiftUI (iOS 16.1) for the compiler to type-check the app on Linux. Nothing here runs.
// Signatures copy Apple's. Add what the app starts using; leave out anything newer than iOS 16.1.
@_exported import FoundationNetworking     // part of Foundation on Apple's systems
@_exported import Foundation
import CoreText
private func none<T>() -> T { fatalError() }

// MARK: Views
@MainActor public protocol View { associatedtype Body: View; @ViewBuilder var body: Body { get } }
extension Never: View { public var body: Never { fatalError() } }
public protocol Prim: View where Body == Never {}
extension Prim { public var body: Never { fatalError() } }
@resultBuilder public enum ViewBuilder {
    public static func buildExpression<C: View>(_ c: C) -> C { c }
    public static func buildBlock() -> EmptyView { none() }
    public static func buildBlock<C: View>(_ c: C) -> C { c }
    public static func buildBlock<each C: View>(_ c: repeat each C) -> TupleView<(repeat each C)> { none() }
    public static func buildIf<C: View>(_ c: C?) -> C? { c }
    public static func buildEither<A: View, B: View>(first: A) -> _ConditionalContent<A, B> { none() }
    public static func buildEither<A: View, B: View>(second: B) -> _ConditionalContent<A, B> { none() }
}
public struct TupleView<T>: Prim {}
public struct _ConditionalContent<A, B>: Prim {}
extension Optional: View where Wrapped: View { public var body: Never { fatalError() } }
public struct EmptyView: Prim { public init() {} }
public struct Group<C>: Prim { }
extension Group where C: View { public init(@ViewBuilder content: () -> C) {} }
public struct HStack<C: View>: Prim { public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) {} }
public struct VStack<C: View>: Prim { public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) {} }
public struct ZStack<C: View>: Prim { public init(alignment: Alignment = .center, @ViewBuilder content: () -> C) {} }
public struct Grid<C: View>: Prim { public init(alignment: Alignment = .center, horizontalSpacing: CGFloat? = nil, verticalSpacing: CGFloat? = nil, @ViewBuilder content: () -> C) {} }
public struct GridRow<C: View>: Prim { public init(alignment: VerticalAlignment? = nil, @ViewBuilder content: () -> C) {} }
public struct GridItem { public enum Size { case fixed(CGFloat), flexible(minimum: CGFloat = 10, maximum: CGFloat = .infinity), adaptive(minimum: CGFloat, maximum: CGFloat = .infinity) }
    public init(_ size: Size = .flexible(), spacing: CGFloat? = nil, alignment: Alignment? = nil) {} }
public struct LazyVGrid<C: View>: Prim { public init(columns: [GridItem], alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) {} }
public struct Spacer: Prim { public init(minLength: CGFloat? = nil) {} }
public struct ForEach<D: RandomAccessCollection, ID: Hashable, C: View>: Prim {}
extension ForEach where D.Element: Identifiable, ID == D.Element.ID { public init(_ d: D, @ViewBuilder content: @escaping (D.Element) -> C) {} }
extension ForEach { public init(_ d: D, id: KeyPath<D.Element, ID>, @ViewBuilder content: @escaping (D.Element) -> C) {} }
public struct ScrollView<C: View>: Prim { public init(_ axes: Axis.Set = .vertical, showsIndicators: Bool = true, @ViewBuilder content: () -> C) {} }
public struct ScrollViewProxy { public func scrollTo<ID: Hashable>(_ id: ID, anchor: UnitPoint? = nil) {} }
public struct ScrollViewReader<C: View>: Prim { public init(@ViewBuilder content: @escaping (ScrollViewProxy) -> C) {} }
public struct GeometryProxy { public var size: CGSize { .zero } }
public struct GeometryReader<C: View>: Prim { public init(@ViewBuilder content: @escaping (GeometryProxy) -> C) {} }
public struct NavigationStack<C: View>: Prim { public init(@ViewBuilder root: () -> C) {} }
public struct Form<C: View>: Prim { public init(@ViewBuilder content: () -> C) {} }
public struct List<C: View>: Prim { public init(@ViewBuilder content: () -> C) {} }
public struct Section<P, C, F>: Prim {}
extension Section where P: View, C: View, F: View { public init(@ViewBuilder content: () -> C, @ViewBuilder header: () -> P, @ViewBuilder footer: () -> F) {} }
extension Section where P: View, C: View, F == EmptyView { public init(@ViewBuilder content: () -> C, @ViewBuilder header: () -> P) {} }
extension Section where P == EmptyView, C: View, F: View { public init(@ViewBuilder content: () -> C, @ViewBuilder footer: () -> F) {} }
extension Section where P == EmptyView, C: View, F == EmptyView { public init(@ViewBuilder content: () -> C) {} }
extension Section where P == Text, C: View, F == EmptyView { public init<S: StringProtocol>(_ t: S, @ViewBuilder content: () -> C) {} }
public struct Toggle<L: View>: Prim {}
extension Toggle where L == Text { public init<S: StringProtocol>(_ t: S, isOn: Binding<Bool>) {} }
public struct Slider<L: View, V: View>: Prim {}
extension Slider where L == EmptyView, V == EmptyView { public init<N: BinaryFloatingPoint>(value: Binding<N>, in r: ClosedRange<N>, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where N.Stride: BinaryFloatingPoint {} }
public struct TextField<L: View>: Prim {}
extension TextField where L == Text { public init<S: StringProtocol>(_ t: S, text: Binding<String>) {} }
public struct SecureField<L: View>: Prim {}
extension SecureField where L == Text { public init<S: StringProtocol>(_ t: S, text: Binding<String>) {} }
public struct ProgressView<L: View, V: View>: Prim {}
extension ProgressView where L == EmptyView, V == EmptyView { public init() {}; public init<N: BinaryFloatingPoint>(value: N?, total: N = 1.0) {} }
public struct Picker<L: View, S: Hashable, C: View>: Prim {}
extension Picker where L == Text { public init<T: StringProtocol>(_ t: T, selection: Binding<S>, @ViewBuilder content: () -> C) {} }
public struct DatePicker<L: View>: Prim {}
extension DatePicker where L == Text { public init<S: StringProtocol>(_ t: S, selection: Binding<Date>) {} }
public struct Label<T: View, I: View>: Prim {}
extension Label where T == Text, I == Image { public init<S: StringProtocol>(_ t: S, systemImage: String) {} }
public struct Menu<L: View, C: View>: Prim { public init(@ViewBuilder content: () -> C, @ViewBuilder label: () -> L) {} }
public struct ShareLink<L: View>: Prim { public init(item: URL, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> L) {} }
public protocol PickerStyle {}
public struct SegmentedPickerStyle: PickerStyle {}
extension PickerStyle where Self == SegmentedPickerStyle { public static var segmented: SegmentedPickerStyle { none() } }
public struct ButtonRole { public static let cancel = ButtonRole(), destructive = ButtonRole() }
public struct Button<L: View>: Prim { public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> L) {} }
extension Button where L == Text {
    public init<S: StringProtocol>(_ t: S, action: @escaping @MainActor () -> Void) {}
    public init<S: StringProtocol>(_ t: S, role: ButtonRole?, action: @escaping @MainActor () -> Void) {}
}
public struct LocalizedStringKey: ExpressibleByStringInterpolation {
    public init(stringLiteral value: String) {}
    public init(stringInterpolation: Interp) {}
    public struct Interp: StringInterpolationProtocol {
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ s: String) {}
        public mutating func appendInterpolation<T>(_ v: T) {}
        public mutating func appendInterpolation<T: CVarArg>(_ v: T, specifier: String) {}
    }
}
extension Text: Prim {}
public struct Text {
    public struct DateStyle { public static let date = DateStyle() }
    public enum Case { case uppercase, lowercase }
    public init(_ k: LocalizedStringKey) {}
    @_disfavoredOverload public init<S: StringProtocol>(_ s: S) {}
    public init(_ d: Date, style: DateStyle) {}
    public func font(_ f: Font?) -> Text { self }
    public func foregroundColor(_ c: Color?) -> Text { self }
    public func bold() -> Text { self }
    public func monospacedDigit() -> Text { self }
    public func strikethrough(_ on: Bool = true, color: Color? = nil) -> Text { self }
}
public struct Image: Prim {
    public enum TemplateRenderingMode { case template, original }
    public init(systemName: String) {}
    public func resizable() -> Image { self }
}
public enum ContentMode { case fit, fill }
public struct ProposedViewSize {}

// MARK: Shapes and styles
public protocol ShapeStyle {}
extension Color: Prim {}
public struct Color: ShapeStyle, Hashable {
    public init(red: Double, green: Double, blue: Double, opacity: Double = 1) {}
    public init(white: Double, opacity: Double = 1) {}
    public nonisolated static var white: Color { fatalError() }; public nonisolated static var black: Color { fatalError() }; public nonisolated static var gray: Color { fatalError() }; public nonisolated static var clear: Color { fatalError() }
    public func opacity(_ o: Double) -> Color { self }
}
extension ShapeStyle where Self == Color { public static var white: Color { none() }; public static var black: Color { none() }; public static var clear: Color { none() }; public static var gray: Color { none() } }
public struct Gradient: ShapeStyle { public struct Stop { public init(color: Color, location: CGFloat) {} }
    public init(colors: [Color]) {}; public init(stops: [Stop]) {} }
extension LinearGradient: Prim {}
public struct LinearGradient: ShapeStyle { public init(colors: [Color], startPoint: UnitPoint, endPoint: UnitPoint) {} }
public struct UnitPoint: Hashable { public static let top = UnitPoint(), bottom = UnitPoint(), center = UnitPoint(), leading = UnitPoint(), topLeading = UnitPoint() }
public struct StrokeStyle { public init(lineWidth: CGFloat = 1, lineCap: CGLineCap = .butt, lineJoin: CGLineJoin = .miter, miterLimit: CGFloat = 10, dash: [CGFloat] = [], dashPhase: CGFloat = 0) {} }
public enum CGLineCap { case butt, round, square }
public enum CGLineJoin { case miter, round, bevel }
public struct FillStyle { public init() {} }
public protocol Shape: View { func path(in rect: CGRect) -> Path }
extension Shape {
    public var body: Never { fatalError() }
    public func fill<S: ShapeStyle>(_ s: S, style: FillStyle = FillStyle()) -> _Shaped { none() }
    public func stroke<S: ShapeStyle>(_ s: S, lineWidth: CGFloat = 1) -> _Shaped { none() }
    public func stroke<S: ShapeStyle>(_ s: S, style: StrokeStyle) -> _Shaped { none() }
}
public struct _Shaped: Prim {}
public struct Circle: Shape { public init() {}; public func path(in rect: CGRect) -> Path { Path() } }
public struct Capsule: Shape { public init() {}; public func path(in rect: CGRect) -> Path { Path() } }
public struct Rectangle: Shape { public init() {}; public func path(in rect: CGRect) -> Path { Path() } }
public struct RoundedRectangle: Shape { public init(cornerRadius: CGFloat) {}; public func path(in rect: CGRect) -> Path { Path() } }
public struct Angle { public static func degrees(_ d: Double) -> Angle { Angle() }; public static func radians(_ d: Double) -> Angle { Angle() } }
extension Path: Shape {}
public struct Path {
    public init() {}; public init(_ r: CGRect) {}; public init(ellipseIn r: CGRect) {}
    public init(roundedRect r: CGRect, cornerRadius: CGFloat) {}
    public func path(in rect: CGRect) -> Path { self }
    public mutating func move(to p: CGPoint) {}
    public mutating func addLine(to p: CGPoint) {}
    public mutating func addQuadCurve(to p: CGPoint, control: CGPoint) {}
    public mutating func addArc(center: CGPoint, radius: CGFloat, startAngle: Angle, endAngle: Angle, clockwise: Bool) {}
    public mutating func addPath(_ p: Path) {}
    public mutating func closeSubpath() {}
}
public struct GraphicsContext {
    public struct Shading { public static func color(_ c: Color) -> Shading { none() }
        public static func linearGradient(_ g: Gradient, startPoint: CGPoint, endPoint: CGPoint) -> Shading { none() }
        public static func radialGradient(_ g: Gradient, center: CGPoint, startRadius: CGFloat, endRadius: CGFloat) -> Shading { none() } }
    public struct Filter { public static func shadow(color: Color = .black, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> Filter { none() }
        public static func blur(radius: CGFloat) -> Filter { none() } }
    public mutating func addFilter(_ f: Filter) {}
    public mutating func translateBy(x: CGFloat, y: CGFloat) {}
    public mutating func scaleBy(x: CGFloat, y: CGFloat) {}
    public mutating func rotate(by: Angle) {}
    public func fill(_ p: Path, with: Shading, style: FillStyle = FillStyle()) {}
    public func stroke(_ p: Path, with: Shading, lineWidth: CGFloat = 1) {}
    public func stroke(_ p: Path, with: Shading, style: StrokeStyle) {}
    public func draw(_ t: Text, at: CGPoint, anchor: UnitPoint = .center) {}
}
public struct Canvas: Prim { public init(opaque: Bool = false, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void) {} }
public protocol TimelineSchedule {}
public struct TimelineViewContext { public var date: Date { none() } }
public struct TimelineView<Sch, C>: Prim {}
extension TimelineView where Sch: TimelineSchedule, C: View { public init(_ s: Sch, @ViewBuilder content: @escaping (TimelineViewContext) -> C) {} }
extension AnimationTimelineSchedule: TimelineSchedule {}
extension TimelineSchedule where Self == AnimationTimelineSchedule {
    public static var animation: Self { none() }
    public static func animation(minimumInterval: Double? = nil, paused: Bool = false) -> Self { none() } }
public struct AnimationTimelineSchedule {}

// MARK: Values
public struct Font { public enum Design { case `default`, rounded, serif, monospaced }
    public struct Weight { public static let medium = Weight(), semibold = Weight(), bold = Weight(), heavy = Weight(), black = Weight() }
    public static let largeTitle = Font(), title = Font(), title2 = Font(), title3 = Font(), headline = Font(), subheadline = Font(), body = Font(), callout = Font(), footnote = Font(), caption = Font(), caption2 = Font()
    public static func system(size: CGFloat, weight: Weight? = nil, design: Design? = nil) -> Font { Font() }
    public init() {}
    public init(_ f: CTFont) {}
    public func weight(_ w: Weight) -> Font { self } }
public struct HorizontalAlignment { public static let leading = Self(), center = Self(), trailing = Self() }
public struct VerticalAlignment { public static let top = Self(), center = Self(), bottom = Self() }
public struct Alignment { public static let center = Self(), leading = Self(), trailing = Self(), top = Self(), bottom = Self(), topLeading = Self(), topTrailing = Self(), bottomLeading = Self(), bottomTrailing = Self() }
public enum TextAlignment { case leading, center, trailing }
public enum Axis { public struct Set: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let horizontal = Set(rawValue: 1), vertical = Set(rawValue: 2) } }
public struct Edge { public struct Set: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }
    public static let top = Set(rawValue: 1), bottom = Set(rawValue: 2), leading = Set(rawValue: 4), trailing = Set(rawValue: 8), horizontal = Set(rawValue: 12), vertical = Set(rawValue: 3), all = Set(rawValue: 15) } }
public struct EdgeInsets { public init() {}; public init(top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat) {} }
public enum Visibility { case automatic, visible, hidden }
public enum ColorScheme { case light, dark }
public enum ScenePhase { case active, inactive, background }
public struct SafeAreaRegions { public static let all = Self(), keyboard = Self(), container = Self() }
public struct PresentationDetent: Hashable { public static let large = Self(), medium = Self() }
public struct SubmitLabel { public static let done = Self() }
public struct ContentTransition { public static func numericText(countsDown: Bool = false) -> Self { none() } }
public struct Animation: Equatable {
    public static let `default` = Animation()
    public static func easeOut(duration: Double) -> Animation { none() }
    public static func easeIn(duration: Double) -> Animation { none() }
    public static func spring(response: Double = 0.55, dampingFraction: Double = 0.825, blendDuration: TimeInterval = 0) -> Animation { none() }
    public static func interpolatingSpring(mass: Double = 1, stiffness: Double, damping: Double, initialVelocity: Double = 0) -> Animation { none() }
}
@discardableResult public func withAnimation<R>(_ a: Animation? = .default, _ body: () throws -> R) rethrows -> R { try body() }
public struct AnyTransition { public static let opacity = Self(); public static func move(edge: EdgeName) -> Self { none() }
    public enum EdgeName { case top, bottom, leading, trailing }
    public static func asymmetric(insertion: Self, removal: Self) -> Self { none() }; public func combined(with: Self) -> Self { self } }
public struct AccessibilityTraits: OptionSet { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let isSelected = Self(rawValue: 1), isButton = Self(rawValue: 2) }
public struct AccessibilityChildBehavior { public static let ignore = Self(), combine = Self() }

// MARK: State
@propertyWrapper public struct State<V> { public init(wrappedValue: V) {}; public init(initialValue: V) {}; public var wrappedValue: V { get { none() } nonmutating set {} }; public var projectedValue: Binding<V> { none() } }
@propertyWrapper @dynamicMemberLookup public struct Binding<V> { public init(projectedValue: Binding<V>) {}; public init(get: @escaping () -> V, set: @escaping (V) -> Void) {}; public var wrappedValue: V { get { none() } nonmutating set {} }; public var projectedValue: Binding<V> { self }
    public subscript<T>(dynamicMember k: WritableKeyPath<V, T>) -> Binding<T> { none() } }
@propertyWrapper public struct GestureState<V> { public init(wrappedValue: V) {}; public var wrappedValue: V { none() }; public var projectedValue: GestureState<V> { self } }
@propertyWrapper public struct FocusState<V: Hashable> { public init() where V == Bool {}; public var wrappedValue: V { get { none() } nonmutating set {} }
    public struct Binding {}; public var projectedValue: Binding { none() } }
@propertyWrapper public struct Environment<V> { public init(_ k: KeyPath<EnvironmentValues, V>) {}; public var wrappedValue: V { none() } }
public protocol EnvironmentKey { associatedtype Value; static var defaultValue: Value { get } }
public struct DismissAction { @MainActor public func callAsFunction() {} }
public struct EnvironmentValues { public subscript<K: EnvironmentKey>(k: K.Type) -> K.Value { get { K.defaultValue } set {} }
    public var accessibilityReduceMotion: Bool { false }; public var isEnabled: Bool { get { true } set {} }
    public var dismiss: DismissAction { none() }; public var scenePhase: ScenePhase { get { .active } set {} } }
public protocol ObservableObject: AnyObject {}
@propertyWrapper public struct Published<V> { public init(wrappedValue: V) {}; public var wrappedValue: V { get { none() } set {} } }
@propertyWrapper public struct AppStorage<V> { public init(wrappedValue: V, _ k: String) where V == Bool {}; public var wrappedValue: V { get { none() } nonmutating set {} }; public var projectedValue: Binding<V> { none() } }
extension AppStorage where V == String { public init(wrappedValue: V, _ key: String) {} }
extension AppStorage where V == Double { public init(wrappedValue: V, _ key: String) {} }
@propertyWrapper @MainActor public struct StateObject<O: ObservableObject> { public init(wrappedValue: @autoclosure @escaping () -> O) {}; public var wrappedValue: O { none() } }
@MainActor @propertyWrapper public struct ObservedObject<T: ObservableObject> { public init(wrappedValue: T) {}; public var wrappedValue: T { none() }; public var projectedValue: Wrapper { none() }
    @dynamicMemberLookup public struct Wrapper { public subscript<V>(dynamicMember k: ReferenceWritableKeyPath<T, V>) -> Binding<V> { none() } } }
@propertyWrapper @MainActor public struct EnvironmentObject<O: ObservableObject> { public nonisolated init() {}; public var wrappedValue: O { none() }; public var projectedValue: Wrapper { none() }
    @dynamicMemberLookup public struct Wrapper { public subscript<T>(dynamicMember k: ReferenceWritableKeyPath<O, T>) -> Binding<T> { none() } } }

// MARK: Gestures, styles, modifiers
public protocol Gesture { associatedtype Value }
public struct Transaction {}
public struct DragGesture: Gesture { public struct Value { public var location: CGPoint { .zero } }; public init(minimumDistance: CGFloat = 10) {} }
public struct _G<V>: Gesture { public typealias Value = V }
extension Gesture { public func onEnded(_ f: @escaping (Value) -> Void) -> _G<Value> { none() }
    public func updating<S>(_ s: GestureState<S>, body: @escaping (Value, inout S, inout Transaction) -> Void) -> _G<Value> { none() } }
public struct ButtonStyleConfiguration { public struct Label: Prim {}; public var label: Label { none() }; public var isPressed: Bool { false } }
@MainActor public protocol ButtonStyle { associatedtype Body: View; typealias Configuration = ButtonStyleConfiguration; @ViewBuilder func makeBody(configuration: Configuration) -> Body }
public struct PlainButtonStyle: ButtonStyle { public func makeBody(configuration: Configuration) -> some View { configuration.label } }
extension ButtonStyle where Self == PlainButtonStyle { public static var plain: PlainButtonStyle { none() } }
public struct PlainTextFieldStyle {}
public protocol TextFieldStyle {}
extension PlainTextFieldStyle: TextFieldStyle {}
extension TextFieldStyle where Self == PlainTextFieldStyle { public static var plain: PlainTextFieldStyle { none() } }
public struct _ModContent<M>: Prim {}
@MainActor public protocol ViewModifier { associatedtype Body: View; typealias Content = _ModContent<Self>; @ViewBuilder func body(content: Content) -> Body }
public struct _M: Prim {}
@MainActor extension View {
    public func modifier<M: ViewModifier>(_ m: M) -> _M { none() }
    public func font(_ f: Font?) -> _M { none() }
    public func fontDesign(_ d: Font.Design?) -> _M { none() }
    public func foregroundStyle<S: ShapeStyle>(_ s: S) -> _M { none() }
    public func tint(_ c: Color?) -> _M { none() }
    public func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> _M { none() }
    public func frame(minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil, minHeight: CGFloat? = nil, idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil, alignment: Alignment = .center) -> _M { none() }
    public func padding(_ e: Edge.Set = .all, _ n: CGFloat? = nil) -> _M { none() }
    public func padding(_ n: CGFloat) -> _M { none() }
    public func background<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> _M { none() }
    public func background<V: View>(_ v: V, alignment: Alignment = .center) -> _M { none() }
    public func background<S: ShapeStyle, T: Shape>(_ s: S, in shape: T) -> _M { none() }
    public func overlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> _M { none() }
    public func overlay<V: View>(_ v: V, alignment: Alignment = .center) -> _M { none() }
    public func shadow(color: Color = .black, radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0) -> _M { none() }
    public func blur(radius: CGFloat, opaque: Bool = false) -> _M { none() }
    public func opacity(_ o: Double) -> _M { none() }
    public func offset(x: CGFloat = 0, y: CGFloat = 0) -> _M { none() }
    public func position(_ p: CGPoint) -> _M { none() }
    public func position(x: CGFloat = 0, y: CGFloat = 0) -> _M { none() }
    public func rotationEffect(_ a: Angle) -> _M { none() }
    public func scaleEffect(_ s: CGFloat) -> _M { none() }
    public func clipped() -> _M { none() }
    public func clipShape<S: Shape>(_ s: S) -> _M { none() }
    public func contentShape<S: Shape>(_ s: S) -> _M { none() }
    public func aspectRatio(_ r: CGFloat? = nil, contentMode: ContentMode) -> _M { none() }
    public func scaledToFill() -> _M { none() }
    public func scaledToFit() -> _M { none() }
    public func fixedSize() -> _M { none() }
    public func fixedSize(horizontal: Bool, vertical: Bool) -> _M { none() }
    public func layoutPriority(_ d: Double) -> _M { none() }
    public func ignoresSafeArea(_ r: SafeAreaRegions = .all) -> _M { none() }
    public func lineLimit(_ n: Int?) -> _M { none() }
    public func lineSpacing(_ n: CGFloat) -> _M { none() }
    public func minimumScaleFactor(_ n: CGFloat) -> _M { none() }
    public func multilineTextAlignment(_ a: TextAlignment) -> _M { none() }
    public func monospacedDigit() -> _M { none() }
    public func strikethrough(_ on: Bool = true, color: Color? = nil) -> _M { none() }
    public func textCase(_ c: Text.Case?) -> _M { none() }
    public func contentTransition(_ t: ContentTransition) -> _M { none() }
    public func animation<V: Equatable>(_ a: Animation?, value: V) -> _M { none() }
    public func transition(_ t: AnyTransition) -> _M { none() }
    public func id<ID: Hashable>(_ id: ID) -> _M { none() }
    public func tag<V: Hashable>(_ v: V) -> _M { none() }
    public func disabled(_ b: Bool) -> _M { none() }
    public func allowsHitTesting(_ b: Bool) -> _M { none() }
    public func gesture<G: Gesture>(_ g: G) -> _M { none() }
    public func buttonStyle<S: ButtonStyle>(_ s: S) -> _M { none() }
    public func textFieldStyle<S: TextFieldStyle>(_ s: S) -> _M { none() }
    public func onAppear(perform: (() -> Void)? = nil) -> _M { none() }
    public func onOpenURL(perform: @escaping (URL) -> Void) -> _M { none() }
    public func onSubmit(_ f: @escaping () -> Void) -> _M { none() }
    public func onChange<V: Equatable>(of v: V, perform: @escaping (V) -> Void) -> _M { none() }
    public func task<T: Equatable>(id: T, priority: TaskPriority = .userInitiated, _ f: @escaping @MainActor @Sendable () async -> Void) -> _M { none() }
    public func task(priority: TaskPriority = .userInitiated, _ f: @escaping @MainActor @Sendable () async -> Void) -> _M { none() }
    public func onDisappear(perform: (() -> Void)? = nil) -> _M { none() }
    public func sheet<I: Identifiable, C: View>(item: Binding<I?>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping (I) -> C) -> _M { none() }
    public func alert<S: StringProtocol, A: View, M: View>(_ t: S, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A, @ViewBuilder message: () -> M) -> _M { none() }
    public func fullScreenCover<C: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> C) -> _M { none() }
    public func navigationBarTitleDisplayMode(_ m: NavigationBarItem.TitleDisplayMode) -> _M { none() }
    public func sheet<C: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> C) -> _M { none() }
    public func alert<S: StringProtocol, A: View>(_ t: S, isPresented: Binding<Bool>, @ViewBuilder actions: () -> A) -> _M { none() }
    public func contextMenu<C: View>(@ViewBuilder menuItems: () -> C) -> _M { none() }
    public func navigationTitle<S: StringProtocol>(_ s: S) -> _M { none() }
    public func toolbar<C: View>(@ViewBuilder content: () -> C) -> _M { none() }
    public func scrollContentBackground(_ v: Visibility) -> _M { none() }
    public func listRowBackground<V: View>(_ v: V?) -> _M { none() }
    public func listRowInsets(_ e: EdgeInsets?) -> _M { none() }
    public func presentationDetents(_ d: Set<PresentationDetent>) -> _M { none() }
    public func focused(_ b: FocusState<Bool>.Binding) -> _M { none() }
    public func autocorrectionDisabled(_ b: Bool = true) -> _M { none() }
    public func pickerStyle<S: PickerStyle>(_ s: S) -> _M { none() }
    public func submitLabel(_ l: SubmitLabel) -> _M { none() }
    public func preferredColorScheme(_ c: ColorScheme?) -> _M { none() }
    public func environment<V>(_ k: WritableKeyPath<EnvironmentValues, V>, _ v: V) -> _M { none() }
    public func environmentObject<T: ObservableObject>(_ o: T) -> _M { none() }
    public func accessibilityHidden(_ b: Bool) -> _M { none() }
    public func accessibilityLabel<S: StringProtocol>(_ s: S) -> _M { none() }
    public func accessibilityIdentifier(_ s: String) -> _M { none() }
    public func accessibilityElement(children: AccessibilityChildBehavior = .ignore) -> _M { none() }
    public func accessibilityAddTraits(_ t: AccessibilityTraits) -> _M { none() }
}
@MainActor public protocol Scene {}
public struct WindowGroup<C: View>: Scene { public init(@ViewBuilder content: () -> C) {} }
@resultBuilder public enum SceneBuilder { public static func buildBlock<S: Scene>(_ s: S) -> S { s } }
@MainActor public protocol App { associatedtype Body: Scene; @SceneBuilder var body: Body { get }; init() }
extension App { public static func main() {} }

// Linux's Foundation returns NSURL here; Apple's returns URL.
extension Bundle { public func urls(forResourcesWithExtension ext: String?, subdirectory: String?) -> [URL]? { nil } }
extension URL { public static var documentsDirectory: URL { none() } }

public struct NavigationBarItem { public enum TitleDisplayMode { case automatic, inline, large } }
