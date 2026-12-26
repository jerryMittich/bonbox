import Foundation
import SwiftData

/// Single model container shared by the whole app.
enum Persistence {
    static let container: ModelContainer = {
        do {
            if DemoMode.isActive {
                let container = try ModelContainer(for: Purchase.self,
                                                   configurations: ModelConfiguration(isStoredInMemoryOnly: true))
                DemoMode.seed(container)
                return container
            }
            return try ModelContainer(for: Purchase.self)
        } catch {
            fatalError("Unable to create model container: \(error)")
        }
    }()
}
