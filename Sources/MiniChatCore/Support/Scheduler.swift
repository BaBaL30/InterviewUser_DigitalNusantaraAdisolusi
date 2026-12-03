import Foundation

protocol Cancellable {
    func cancel()
}

protocol Scheduler {
    func schedule(after delay: TimeInterval, _ action: @escaping () -> Void) -> Cancellable
}

extension DispatchWorkItem: Cancellable {}

struct DispatchScheduler: Scheduler {
    let queue: DispatchQueue

    func schedule(after delay: TimeInterval, _ action: @escaping () -> Void) -> Cancellable {
        let workItem = DispatchWorkItem(block: action)
        queue.asyncAfter(deadline: .now() + delay, execute: workItem)
        return workItem
    }
}
