import Foundation

/// Where the announcer's voice comes from.
public enum VoiceEngine: String, CaseIterable, Identifiable, Sendable {
    case apple, device
    public var id: String { rawValue }
    public var title: String { self == .apple ? "Apple" : "Kokoro on this device" }
}

public struct KokoroVoice: Equatable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let detail: String

    /// English voices only. Kokoro's names start with the accent and sex: "bm_george".
    public static func named(_ ids: [String]) -> [KokoroVoice] {
        let places: [Character: String] = ["a": "United States", "b": "United Kingdom"]
        return ids.compactMap { id in
            let parts = id.split(separator: "_", maxSplits: 1)
            guard parts.count == 2, parts[0].count == 2, let place = parts[0].first.flatMap({ places[$0] }) else { return nil }
            let name = parts[1].split(separator: "_").map(\.capitalized).joined(separator: " ")
            return KokoroVoice(id: id, name: name, detail: (parts[0].last == "f" ? "Woman, " : "Man, ") + place)
        }.sorted { ($0.detail, $0.name) < ($1.detail, $1.name) }
    }
}

/// Recorded lines on disk: one folder per voice, with file names that say which players are mentioned.
public struct ClipStore {
    private let folder: URL
    private var clips: [String: [String: (file: String, bytes: Int)]] = [:]
    public private(set) var bytes = 0

    public init(folder: URL) {
        self.folder = folder
        let fm = FileManager.default
        for voice in (try? fm.contentsOfDirectory(atPath: folder.path)) ?? [] {
            let dir = folder.appendingPathComponent(voice)
            for file in (try? fm.contentsOfDirectory(atPath: dir.path)) ?? [] where [".mp3", ".m4a"].contains(String(file.suffix(4))) {
                let size = (try? fm.attributesOfItem(atPath: dir.appendingPathComponent(file).path)[.size] as? NSNumber)?.intValue ?? 0
                clips[voice, default: [:]][String(file.prefix(16))] = (file, size)
                bytes += size
            }
        }
    }

    /// The same on every launch, unlike Swift's own hashes.
    static func hash(_ s: String) -> String {
        let h = s.utf8.reduce(0xcbf2_9ce4_8422_2325 as UInt64) { ($0 ^ UInt64($1)) &* 0x100_0000_01b3 }
        let hex = String(h, radix: 16)
        return String(repeating: "0", count: 16 - hex.count) + hex
    }

    public func has(_ text: String, voice: String) -> Bool { clips[Self.hash(voice)]?[Self.hash(text)] != nil }

    public func clip(_ text: String, voice: String) -> URL? {
        let v = Self.hash(voice)
        return clips[v]?[Self.hash(text)].map { folder.appendingPathComponent(v).appendingPathComponent($0.file) }
    }

    public mutating func save(_ audio: Data, _ text: String, voice: String, about names: [String]) throws {
        let v = Self.hash(voice), key = Self.hash(text)
        let dir = folder.appendingPathComponent(v)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let file = ([key] + Set(names).sorted().map(Self.hash)).joined(separator: "_")
            + (audio.dropFirst(4).starts(with: Data("ftyp".utf8)) ? ".m4a" : ".mp3")
        try audio.write(to: dir.appendingPathComponent(file), options: .atomic)
        if let old = clips[v]?[key] {
            bytes -= old.bytes
            if old.file != file { try? FileManager.default.removeItem(at: dir.appendingPathComponent(old.file)) }
        }
        clips[v, default: [:]][key] = (file, audio.count)
        bytes += audio.count
    }

    /// Deletes everything that mentions someone, in every voice.
    public mutating func forget(_ name: String) {
        let mark = "_" + Self.hash(name)
        for (voice, lines) in clips {
            for (key, clip) in lines where clip.file.contains(mark) {
                try? FileManager.default.removeItem(at: folder.appendingPathComponent(voice).appendingPathComponent(clip.file))
                clips[voice]?[key] = nil
                bytes -= clip.bytes
            }
        }
    }

    public mutating func empty() {
        try? FileManager.default.removeItem(at: folder)
        clips = [:]
        bytes = 0
    }
}

/// Something that went wrong, already in plain words.
public enum VoiceError: Error, Equatable {
    case local(String)
    public var message: String {
        switch self { case .local(let why): return why }
    }
}
