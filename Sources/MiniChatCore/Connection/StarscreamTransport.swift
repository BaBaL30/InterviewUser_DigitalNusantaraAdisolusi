import Foundation
import os.log
import Starscream

final class StarscreamTransport: WebSocketTransport {
    var onEvent: ((WebSocketTransportEvent) -> Void)?

    // Starscream ignores NWConnection's `.waiting` state (e.g. connection refused), so a dead server never reports failure.
    private static let connectTimeout: TimeInterval = 5

    private let url: URL
    private let callbackQueue: DispatchQueue
    private var socket: WebSocket?
    private var isOpen = false
    private var connectTimeoutWorkItem: DispatchWorkItem?
    private let log = OSLog(subsystem: "MiniChatSDK", category: "Transport")

    init(url: URL, callbackQueue: DispatchQueue) {
        self.url = url
        self.callbackQueue = callbackQueue
    }

    deinit {
        socket?.forceDisconnect()
    }

    func connect() {
        dispatchPrecondition(condition: .onQueue(callbackQueue))
        detachSocket()?.forceDisconnect()
        // A fresh socket per attempt avoids leftover engine state from the previous connection.
        let socket = WebSocket(request: URLRequest(url: url, timeoutInterval: Self.connectTimeout))
        socket.callbackQueue = callbackQueue
        socket.onEvent = { [weak self, weak socket] event in
            guard let self = self, let socket = socket, socket === self.socket else { return }
            self.handle(event)
        }
        self.socket = socket
        socket.connect()
        scheduleConnectTimeout(for: socket)
    }

    func disconnect() {
        dispatchPrecondition(condition: .onQueue(callbackQueue))
        detachSocket()?.disconnect()
    }

    func send(_ text: String, completion: @escaping (_ didWrite: Bool) -> Void) {
        dispatchPrecondition(condition: .onQueue(callbackQueue))
        // Starscream silently drops writes on a closed socket and never calls the completion.
        guard isOpen, let socket = socket else {
            completion(false)
            return
        }
        socket.write(string: text) { [callbackQueue] in
            callbackQueue.async { completion(true) }
        }
    }

    private func scheduleConnectTimeout(for socket: WebSocket) {
        let workItem = DispatchWorkItem { [weak self, weak socket] in
            guard let self = self, let socket = socket, socket === self.socket, !self.isOpen else { return }
            self.close(reason: "connect timeout")
        }
        connectTimeoutWorkItem = workItem
        callbackQueue.asyncAfter(deadline: .now() + Self.connectTimeout, execute: workItem)
    }

    private func detachSocket() -> WebSocket? {
        connectTimeoutWorkItem?.cancel()
        connectTimeoutWorkItem = nil
        let previous = socket
        previous?.onEvent = nil
        socket = nil
        isOpen = false
        return previous
    }

    private func handle(_ event: WebSocketEvent) {
        switch event {
        case .connected:
            isOpen = true
            connectTimeoutWorkItem?.cancel()
            onEvent?(.connected)
        case .text(let text):
            onEvent?(.text(text))
        case .disconnected(let reason, let code):
            close(reason: "\(reason) (\(code))")
        case .error(let error):
            close(reason: error.map { String(describing: $0) })
        case .cancelled, .peerClosed:
            close(reason: nil)
        case .binary, .ping, .pong, .viabilityChanged, .reconnectSuggested:
            break
        }
    }

    private func close(reason: String?) {
        os_log("Socket closed: %{public}@", log: log, type: .debug, reason ?? "no reason")
        detachSocket()?.forceDisconnect()
        onEvent?(.disconnected(reason: reason))
    }
}
