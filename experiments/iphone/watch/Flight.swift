// Shared display-only payload. No pairing, transcript or transport data in the widget.
import ActivityKit

@available(iOS 16.2, *)
struct Flight: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        let status: String
        let project: String
        let headline: String
    }
}
