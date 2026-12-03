import Foundation
import MiniChatCore

struct ConnectionBannerViewModel: Equatable {
    enum Style: Equatable {
        case warning
        case success
    }

    let text: String
    let style: Style
}

final class ChatViewModel {
    enum Update {
        case insertedRow(at: Int, isOwnMessage: Bool)
        case updatedRow(at: Int)
        case banner(ConnectionBannerViewModel?)
        case sendEnabled(Bool)
    }

    var onUpdate: ((Update) -> Void)?

    let title: String
    private(set) var rows: [MessageCellViewModel] = []
    private(set) var isSendEnabled = false

    private static let connectedBannerDuration: TimeInterval = 1.5

    private let service: ChatService
    private var messages: [ChatMessage] = []
    private var rowIndexByID: [UUID: Int] = [:]
    private var hideBannerWorkItem: DispatchWorkItem?
    private var isRecoveringConnection = false
    private let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    init(service: ChatService, title: String) {
        self.service = service
        self.title = title

        // The single hop to the main thread: everything below runs on main.
        service.onMessage = { [weak self] message in
            DispatchQueue.main.async { self?.append(message) }
        }
        service.onStatusChange = { [weak self] id, status in
            DispatchQueue.main.async { self?.updateStatus(of: id, to: status) }
        }
        service.onConnectionStateChange = { [weak self] state in
            DispatchQueue.main.async { self?.showBanner(for: state) }
        }
    }

    deinit {
        hideBannerWorkItem?.cancel()
        service.stop()
    }

    func start() {
        service.start()
    }

    func textDidChange(_ text: String) {
        setSendEnabled(!text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    @discardableResult
    func send(_ text: String) -> Bool {
        guard isSendEnabled else { return false }
        service.send(text: text)
        setSendEnabled(false)
        return true
    }

    private func setSendEnabled(_ isEnabled: Bool) {
        guard isEnabled != isSendEnabled else { return }
        isSendEnabled = isEnabled
        onUpdate?(.sendEnabled(isEnabled))
    }

    private func append(_ message: ChatMessage) {
        rowIndexByID[message.id] = messages.count
        messages.append(message)
        rows.append(makeRow(for: message))
        onUpdate?(.insertedRow(at: rows.count - 1, isOwnMessage: message.direction == .outgoing))
    }

    private func updateStatus(of id: UUID, to status: MessageStatus) {
        guard let index = rowIndexByID[id], messages[index].status != status else { return }
        messages[index].status = status
        rows[index] = makeRow(for: messages[index])
        onUpdate?(.updatedRow(at: index))
    }

    private func makeRow(for message: ChatMessage) -> MessageCellViewModel {
        let isOutgoing = message.direction == .outgoing
        return MessageCellViewModel(
            id: message.id,
            text: message.text,
            isOutgoing: isOutgoing,
            timeText: timeFormatter.string(from: message.sentAt),
            statusText: isOutgoing ? Self.statusText(for: message.status) : nil
        )
    }

    private static func statusText(for status: MessageStatus) -> String {
        switch status {
        case .queued: return "Antri"
        case .sending: return "Mengirim"
        case .sent: return "Terkirim"
        case .failed: return "Gagal"
        }
    }

    private func showBanner(for state: ConnectionState) {
        hideBannerWorkItem?.cancel()
        switch state {
        case .connecting:
            // A retry can take up to the connect timeout, so keep telling the user the connection was lost.
            let text = isRecoveringConnection ? "Terputus — menghubungkan ulang…" : "Menghubungkan…"
            onUpdate?(.banner(ConnectionBannerViewModel(text: text, style: .warning)))
        case .waitingToReconnect(_, let delay):
            isRecoveringConnection = true
            let seconds = Int(delay.rounded(.up))
            onUpdate?(.banner(ConnectionBannerViewModel(text: "Terputus — mencoba lagi dalam \(seconds) dtk", style: .warning)))
        case .connected:
            isRecoveringConnection = false
            onUpdate?(.banner(ConnectionBannerViewModel(text: "Terhubung", style: .success)))
            let workItem = DispatchWorkItem { [weak self] in self?.onUpdate?(.banner(nil)) }
            hideBannerWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.connectedBannerDuration, execute: workItem)
        case .idle, .disconnected:
            isRecoveringConnection = false
            onUpdate?(.banner(nil))
        }
    }
}
