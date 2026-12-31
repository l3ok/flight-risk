import FlightRiskCore
import Security
import SwiftUI

/// The clubs this device belongs to: who's in them, what's on, and getting club games to the server.
@MainActor
final class ClubHouse: ObservableObject {
    /// Nil in a build that wasn't given a server, which then has no clubs.
    let server: ClubServer?
    @Published private(set) var seats: [ClubSeat]
    /// The last thing heard from each club, kept so that a club game can start without a signal.
    @Published private(set) var overviews: [String: ClubOverview]
    @Published private(set) var outbox: ClubOutbox
    /// Goes up when there are new results, so tables know to ask again.
    @Published private(set) var results = 0
    /// The game being watched.
    @Published var watched: Match?
    @Published var isOpen = false
    /// An invite link that was just tapped.
    @Published var invite: ClubLink?
    @Published var trouble: String?
    @Published private var chosen: String?

    private struct Shelf: Codable { var overviews: [String: ClubOverview] = [:], outbox = ClubOutbox() }
    private let file: URL
    private let testing: Bool
    private var pump: Task<Void, Never>?

    init(folder: URL, testing: Bool) {
        let address = Bundle.main.object(forInfoDictionaryKey: "ClubServer") as? String ?? ""
        server = URL(string: address).flatMap { $0.scheme == "https" && $0.host != nil ? ClubServer(url: $0) : nil }
        self.testing = testing
        file = folder.appendingPathComponent("clubs.json")
        if testing { try? FileManager.default.removeItem(at: file) }
        let shelf = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Shelf.self, from: $0) } ?? Shelf()
        seats = testing ? [] : Vault.load()
        overviews = shelf.overviews
        outbox = shelf.outbox
        send()
    }

    /// The club on show.
    var current: ClubSeat? { seats.first { $0.id == chosen } ?? seats.first }
    func choose(_ id: String) { chosen = id }

    private func save() {
        try? JSONEncoder().encode(Shelf(overviews: overviews, outbox: outbox)).write(to: file, options: .atomic)
    }

    // MARK: - Coming and going

    func open(_ url: URL) {
        guard let server, let link = ClubLink(url, server: server.url) else { return }
        if seats.contains(where: { $0.id == link.club }) { chosen = link.club } else { invite = link }
        isOpen = true
    }

    func close() {
        isOpen = false
        invite = nil
        watched = nil
    }

    func moveIn(_ seat: ClubSeat) async {
        seats.append(seat)
        if !testing { Vault.save(seats) }
        chosen = seat.id
        invite = nil
        await refresh(seat)
    }

    /// Forgets a club this device is no longer part of.
    func moveOut(_ seat: ClubSeat) {
        seats.removeAll { $0.id == seat.id }
        if !testing { Vault.save(seats) }
        overviews[seat.id] = nil
        outbox.forget(club: seat.id)
        watched = nil
        save()
    }

    // MARK: - Talking to the server

    /// Runs something that may fail and says so if it does. True if it worked.
    @discardableResult
    func attempt(_ work: (ClubServer) async throws -> Void) async -> Bool {
        guard let server else { return false }
        do {
            try await work(server)
            return true
        } catch {
            if !Task.isCancelled { trouble = Self.words(error) }
            return false
        }
    }

    static func words(_ error: Error) -> String {
        (error as? ClubRefusal)?.message ?? (error is URLError ? "Can't reach the club. Is there a signal?" : "The club said something odd. Is the app up to date?")
    }

    /// False if this device isn't in the club any more.
    @discardableResult
    func refresh(_ seat: ClubSeat) async -> Bool {
        guard let server else { return false }
        do {
            let fresh = try await server.overview(seat)
            guard let i = seats.firstIndex(where: { $0.id == seat.id }) else { return false }
            overviews[seat.id] = fresh
            if seats[i].name != fresh.name {
                seats[i].name = fresh.name
                if !testing { Vault.save(seats) }
            }
            save()
        } catch let e as ClubRefusal where e.status == 401 || e.status == 404 {
            if seats.contains(where: { $0.id == seat.id }) {
                moveOut(seat)
                trouble = "You're not in \(seat.name) any more."
            }
            return false
        } catch {}      // no signal: the last known state will do
        return true
    }

    /// Keeps a club up to date until cancelled, dart by dart.
    func follow(_ seat: ClubSeat) async {
        guard let server else { return }
        while !Task.isCancelled {
            guard await refresh(seat) else { return }
            await catchUp(seat)
            results += 1
            let socket = URLSession.shared.webSocketTask(with: server.watchRequest(seat))
            socket.resume()
            // Any answer counts as a sign of life, or the connection would time out in a quiet hour.
            let pulse = Task {
                while !Task.isCancelled {
                    try? await Task.sleep(nanoseconds: 20_000_000_000)
                    try? await socket.send(.string("ping"))
                }
            }
            await withTaskCancellationHandler {
                while let message = try? await socket.receive() {
                    if case .string(let text) = message { await hear(text, seat) }
                }
            } onCancel: { socket.cancel(with: .goingAway, reason: nil) }
            pulse.cancel()
            socket.cancel(with: .goingAway, reason: nil)
            try? await Task.sleep(nanoseconds: 3_000_000_000)
        }
    }

    private func hear(_ text: String, _ seat: ClubSeat) async {
        guard let news = try? JSONDecoder().decode(ClubNews.self, from: Data(text.utf8)) else { return }
        if let m = news.live {
            overviews[seat.id]?.update(m)
            if watched?.id == m.id { watched = m }
        }
        if let id = news.over {
            overviews[seat.id]?.drop(id)
            if watched?.id == id {
                watched = nil
                trouble = "That game was called off."
            }
        }
        switch news.changed {
        case "games": results += 1
        case nil: break
        default: await refresh(seat)
        }
    }

    /// The game on show may have moved on while the connection was down.
    private func catchUp(_ seat: ClubSeat) async {
        guard let server, let old = watched, old.club == seat.id, !old.state.isOver else { return }
        if let now = try? await server.game(seat, old.id), watched?.id == now.id { watched = now }
    }

    /// Shows a finished game from the history.
    func show(_ g: ClubGame, _ seat: ClubSeat) async { await attempt { watched = try await $0.game(seat, g.id) } }

    // MARK: - Club games being scored here

    func post(_ m: Match, calledOff off: Bool = false) {
        guard m.club != nil, server != nil else { return }
        outbox.post(m, calledOff: off)
        save()
        send()
    }

    /// One at a time and in order, for as long as it takes.
    func send() {
        guard let server, pump == nil, !outbox.parcels.isEmpty else { return }
        pump = Task {
            while let parcel = outbox.parcels.first {
                guard let seat = seats.first(where: { $0.id == parcel.club }) else { outbox.forget(club: parcel.club); continue }
                do {
                    try await server.send(parcel, seat)
                    outbox.sent(parcel)
                } catch {
                    if ClubOutbox.worthRetrying(error) {
                        try? await Task.sleep(nanoseconds: 5_000_000_000)
                        continue
                    }
                    outbox.sent(parcel)     // refused, so it always will be
                    trouble = "\(seat.name) didn't take that game: \(Self.words(error))"
                }
                save()
            }
            save()
            pump = nil
        }
    }
}

/// The keys to the clubs, in the keychain.
private enum Vault {
    private static let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "za.flightrisk.clubs", kSecAttrAccount as String: "seats",
    ]

    static func load() -> [ClubSeat] {
        var found: CFTypeRef?
        let ask = query.merging([kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]) { $1 }
        guard SecItemCopyMatching(ask as CFDictionary, &found) == errSecSuccess, let data = found as? Data else { return [] }
        return (try? JSONDecoder().decode([ClubSeat].self, from: data)) ?? []
    }

    static func save(_ seats: [ClubSeat]) {
        guard let data = try? JSONEncoder().encode(seats) else { return }
        // Readable while the phone is locked, but it never leaves this device.
        let new: [String: Any] = [kSecValueData as String: data, kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly]
        if SecItemUpdate(query as CFDictionary, new as CFDictionary) == errSecItemNotFound {
            SecItemAdd(query.merging(new) { $1 } as CFDictionary, nil)
        }
    }
}
