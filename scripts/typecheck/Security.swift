// Declarations only: the keychain, as far as the app uses it.
import Foundation
public typealias CFTypeRef = AnyObject
public typealias CFDictionary = NSDictionary
public typealias CFString = NSString
public typealias OSStatus = Int32
public let errSecSuccess: OSStatus = 0, errSecItemNotFound: OSStatus = -25300
public var kSecClass: CFString { "" }; public var kSecClassGenericPassword: CFString { "" }; public var kSecAttrService: CFString { "" }
public var kSecAttrAccount: CFString { "" }; public var kSecReturnData: CFString { "" }; public var kSecMatchLimit: CFString { "" }
public var kSecMatchLimitOne: CFString { "" }; public var kSecValueData: CFString { "" }; public var kSecAttrAccessible: CFString { "" }
public var kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly: CFString { "" }
public func SecItemCopyMatching(_ q: CFDictionary, _ r: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus { 0 }
public func SecItemUpdate(_ q: CFDictionary, _ a: CFDictionary) -> OSStatus { 0 }
@discardableResult public func SecItemAdd(_ a: CFDictionary, _ r: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus { 0 }
