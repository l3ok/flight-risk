import Foundation
public typealias CFURL = URL
public typealias CFArray = [Any]
public typealias CFNumber = Int
public final class CTFont {}
public final class CTFontDescriptor {}
public func CTFontManagerCreateFontDescriptorsFromURL(_ u: CFURL) -> CFArray? { nil }
public func CTFontDescriptorCreateCopyWithVariation(_ d: CTFontDescriptor, _ axis: CFNumber, _ value: CGFloat) -> CTFontDescriptor { d }
public func CTFontCreateWithFontDescriptor(_ d: CTFontDescriptor, _ size: CGFloat, _ matrix: UnsafePointer<Int>?) -> CTFont { CTFont() }
