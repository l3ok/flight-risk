import Foundation
public typealias CFURL = URL
public enum CTFontManagerScope { case process }
@discardableResult public func CTFontManagerRegisterFontsForURL(_ u: CFURL, _ s: CTFontManagerScope, _ e: UnsafeMutableRawPointer?) -> Bool { true }
