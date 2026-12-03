enum WebSocketTransportEvent: Equatable {
    case connected
    case disconnected(reason: String?)
    case text(String)
}

protocol WebSocketTransport: AnyObject {
    var onEvent: ((WebSocketTransportEvent) -> Void)? { get set }

    func connect()
    func disconnect()
    func send(_ text: String, completion: @escaping (_ didWrite: Bool) -> Void)
}
