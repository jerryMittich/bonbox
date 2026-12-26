import Foundation
import Observation

/// Opens a purchase from outside the list: widget link or tapped reminder.
@Observable
final class Router {
    static let shared = Router()
    var requested: UUID?

    /// bonbox://item/<id>
    func open(_ url: URL) {
        guard url.scheme == "bonbox", url.host() == "item", let id = UUID(uuidString: url.lastPathComponent) else { return }
        requested = id
    }
}
