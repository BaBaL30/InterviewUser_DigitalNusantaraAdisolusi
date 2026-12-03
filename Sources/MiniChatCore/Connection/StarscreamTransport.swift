import Foundation
import os.log
import Starscream

final class StarscreamTransport: WebSocketTransport {
    var onEvent: ((WebSocketTransportEvent) -> Void)?

    private let url: URL
    private let callbackQueue: DispatchQueue
    private var socket: WebSocket?
    private var isOpen = false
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
        let socket = WebSocket(request: URLRequest(url: url))
        socket.callbackQueue = callbackQueue
        socket.onEvent = { [weak self, weak socket] event in
            guard let self = self, let socket = socket, socket === self.socket else { return }
            self.handle(event)
        }
        self.socket = socket
        socket.connect()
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

    private func detachSocket() -> WebSocket? {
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
