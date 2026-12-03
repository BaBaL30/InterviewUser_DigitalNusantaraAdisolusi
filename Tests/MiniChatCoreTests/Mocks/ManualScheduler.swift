import Foundation
@testable import MiniChatCore

final class ManualScheduler: Scheduler {
    private final class Task: Cancellable {
        let fireAt: TimeInterval
        let action: () -> Void
        var isCancelled = false

        init(fireAt: TimeInterval, action: @escaping () -> Void) {
            self.fireAt = fireAt
            self.action = action
        }

        func cancel() {
            isCancelled = true
        }
    }

    private(set) var now: TimeInterval = 0
    private var tasks: [Task] = []

    var pendingDelays: [TimeInterval] {
        tasks.filter { !$0.isCancelled }.map { $0.fireAt - now }
    }

    func schedule(after delay: TimeInterval, _ action: @escaping () -> Void) -> Cancellable {
        let task = Task(fireAt: now + delay, action: action)
        tasks.append(task)
        return task
    }

    func advance(by interval: TimeInterval) {
        let target = now + interval
        while let next = tasks.filter({ !$0.isCancelled && $0.fireAt <= target }).min(by: { $0.fireAt < $1.fireAt }) {
            now = next.fireAt
            next.cancel()
            next.action()
        }
        now = target
        tasks.removeAll { $0.isCancelled }
    }
}
