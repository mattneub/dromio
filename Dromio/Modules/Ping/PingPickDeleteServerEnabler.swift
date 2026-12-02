import Foundation

protocol PingPickDeleteServerEnablerType {
    func enablePickDeleteServer() -> Bool
}

/// Small object embodying the logic of whether the user can pick or delete a server.
/// Moving the logic into a separate object from the processor simplifies testing.
struct PingPickDeleteServerEnabler: PingPickDeleteServerEnablerType {
    func enablePickDeleteServer() -> Bool {
        do {
            let servers = try services.persistence.loadServers()
            guard servers.count > 0 else { return false } // ok to delete / pick the only server
            return true
        } catch {
            return false
        }
    }
}
