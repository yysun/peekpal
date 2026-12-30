// Both Godot threads enqueue copied strings. The main queue owns the single
// foreground request and sequences asynchronous updates before dismissal.
import ActivityKit
import UserNotifications
import Foundation

@available(iOS 16.2, *)
@MainActor private enum Publisher {
    static var current: Activity<Flight>?
    static var pending: Task<Void, Never>?
    static var listening = false

    static func receive(_ command: String, _ status: String, _ project: String, _ headline: String) {
        let state = Flight.ContentState(status: status, project: project, headline: headline)
        let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(150))
        switch command {
        case "start":
            listening = true
            UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
            do {
                current = try Activity.request(attributes: Flight(), content: content)
            } catch {
                NSLog("PeekPal could not start a Live Activity: %@", error.localizedDescription)
            }
        case "update":
            guard let activity = current else { return }
            pending = Task { [previous = pending] in
                await previous?.value
                await activity.update(content)
            }
        case "message", "question", "done":
            guard listening else { return }
            let note = UNMutableNotificationContent()
            if command == "message" {
                guard !headline.isEmpty else { return }
                note.title = "PeekPal"
                note.body = headline
            } else {
                note.title = command == "question" ? "Question waiting" : "Task completed"
                note.body = command == "question" ? "Check the chat on your Mac." : "A PeekPal task finished."
            }
            note.sound = .default
            UNUserNotificationCenter.current().add(UNNotificationRequest(
                identifier: UUID().uuidString, content: note, trigger: nil))
        case "end":
            listening = false
            current = nil
            let activities = Activity<Flight>.activities
            pending = Task { [previous = pending] in
                await previous?.value
                for activity in activities {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
            }
        default: break
        }
    }
}

@_cdecl("peekpal_watch")
public func watch(_ command: UnsafePointer<CChar>, _ status: UnsafePointer<CChar>,
                  _ project: UnsafePointer<CChar>, _ headline: UnsafePointer<CChar>) {
    if #available(iOS 16.2, *) {
        let args = [command, status, project, headline].map { String(cString: $0) }
        DispatchQueue.main.async { Publisher.receive(args[0], args[1], args[2], args[3]) }
    }
}
