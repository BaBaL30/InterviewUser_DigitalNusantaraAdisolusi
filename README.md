# MiniChatSDK

Swift Package (iOS 12+) berisi layar chat UIKit dan koneksi WebSocket dengan reconnect otomatis serta antrian pesan offline.

> Screenshot/GIF menyusul.

## Persyaratan

- Xcode (diuji dengan Xcode 27.2), deployment target iOS 12.0
- Node.js untuk server echo lokal
- XcodeGen untuk Example app

## Instalasi

Tambahkan package lewat Swift Package Manager (Xcode: *File → Add Package Dependencies…*), atau di `Package.swift`:

```swift
.package(url: "https://github.com/BaBaL30/InterviewUser_DigitalNusantaraAdisolusi.git", branch: "main")
```

lalu tambahkan produk `MiniChatSDK` ke target aplikasi.

Pemakaian:

```swift
import MiniChatSDK

MiniChat.configure(url: URL(string: "wss://echo.websocket.org")!)
let chat = MiniChat.makeChatViewController()
navigationController?.pushViewController(chat, animated: true)
```

Konfigurasi lengkap:

```swift
MiniChat.configure(MiniChatConfiguration(
    url: serverURL,
    title: "Support",
    theme: MiniChatTheme(primary: .systemGreen),
    reconnectPolicy: ReconnectPolicy(baseDelay: 1, maxDelay: 15, multiplier: 2, jitter: 0.2)
))
```

## Cara Menjalankan

### Server echo lokal

```bash
cd Server
npm install
npm start
```

Server berjalan di `ws://localhost:8080` dan mengembalikan setiap pesan apa adanya. Untuk mendemokan reconnect, putuskan semua koneksi secara berkala:

```bash
DROP_EVERY_MS=5000 npm start
```

Port bisa diganti dengan variabel `PORT`.

### Example app

```bash
brew install xcodegen
cd Example
xcodegen generate
open MiniChatExample.xcodeproj
```

Jalankan scheme `MiniChatExample`, pilih "Publik" (`wss://echo.websocket.org`) atau "Lokal" (`ws://localhost:8080`), lalu tekan "Buka Chat".

### Test

Core logic dites di macOS. `swift test` butuh XCTest dari Xcode, bukan Command Line Tools:

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
```

## Arsitektur

```
ChatViewController ──binds──▶ ChatViewModel ──▶ ChatService ──▶ ConnectionManager ──▶ WebSocketTransport
       ▲                            │                 │                │                       │
       └──── Update (main) ◀────────┘           OutboxQueue      BackoffCalculator,     StarscreamTransport
                                                MessageCodec     Scheduler, NetworkMonitor
```

- **View** (`ChatViewController`, cell, input bar, banner) hanya merender dan meneruskan aksi user. Tidak tahu soal WebSocket.
- **ViewModel** (`ChatViewModel`) mengubah event domain menjadi baris `MessageCellViewModel`, banner koneksi, dan status tombol kirim. Semua output dikirim di main thread.
- **Service** (`ChatService`) adalah API domain: `start()`, `stop()`, `send(text:)`, dengan callback `onMessage`, `onStatusChange`, dan `onConnectionStateChange`. Ia menggabungkan koneksi, antrian, dan codec di satu serial queue.
- **ConnectionManager** adalah state machine koneksi dan reconnect.
- **Transport** adalah wrapper tipis di atas Starscream, di belakang protocol `WebSocketTransport`.

Semua dependency di-inject lewat initializer. Satu-satunya state global adalah konfigurasi yang disimpan fasad `MiniChat`.

### Struktur folder

```
├── Package.swift
├── Sources/
│   ├── MiniChatCore/          # Foundation saja, dites dengan swift test
│   │   ├── Model/             # ChatMessage, MessageStatus
│   │   ├── Codec/             # MessageCodec
│   │   ├── Connection/        # transport, ConnectionManager, backoff, NetworkMonitor
│   │   ├── Queue/             # OutboxQueue
│   │   ├── Service/           # ChatService
│   │   └── Support/           # Scheduler, Clock
│   └── MiniChatSDK/           # UIKit + public API
│       ├── MiniChat.swift, MiniChatConfiguration.swift
│       ├── DesignSystem/      # token warna, tipografi, spacing, radius, theme
│       └── Chat/              # ViewModel, ViewController, Views/, Keyboard/
├── Tests/MiniChatCoreTests/   # test + Mocks/
├── Example/                   # app contoh (XcodeGen)
└── Server/                    # server echo Node
```

## Keputusan Desain

- **Package di root repo.** `Package.swift` berada di root repository agar bisa langsung dipakai lewat URL Git.
- **Dua target.** `MiniChatCore` hanya Foundation sehingga bisa dites dengan `swift test` di macOS. `MiniChatSDK` berisi UIKit dan public API.
- **File UIKit dibungkus `#if canImport(UIKit)`.** `swift test` di macOS tetap meng-compile semua target, termasuk `MiniChatSDK`. Tanpa guard ini build test di macOS gagal.
- **Starscream dipin `exact: "4.0.8"`.** `URLSessionWebSocketTask` baru ada di iOS 13. `Package.swift` Starscream 4.0.8 tidak membatasi platform minimum, jadi aman untuk iOS 12.
- **Payload non-JSON tampil sebagai pesan masuk.** Apa pun yang tidak bisa di-decode menjadi `{"id","text","sentAt"}`, misalnya banner server publik atau JSON rusak, ditampilkan apa adanya sebagai bubble kiri. Tidak ada pesan yang diam-diam dibuang, dan codec tidak pernah crash.
- **`sentAt` dikirim sebagai epoch milidetik bilangan bulat**, bukan pecahan, supaya mudah dibaca server lain.
- **Status pesan masuk selalu `.sent`.** Status hanya bermakna untuk pesan keluar, jadi tidak dibuat optional.
- **Backoff eksponensial + jitter.** `delay = min(maxDelay, baseDelay × multiplier^attempt)`, lalu dikali faktor acak `1 ± jitter` dan di-clamp ke `[0, maxDelay]`. Jitter mencegah banyak klien reconnect bersamaan setelah server pulih. Sumber acak di-inject supaya test deterministik.
- **`ReconnectPolicy` didefinisikan `public` di `MiniChatCore`** karena dipakai oleh `ConnectionManager` dan juga oleh konfigurasi publik.
- **Queue penuh membuang pesan paling lama dan menandainya `.failed`.** Kapasitas default 100. Pesan terbaru biasanya yang paling relevan bagi user, dan pesan yang dibuang tetap terlihat di UI dengan status "Gagal", bukan hilang diam-diam.
- **`OutboxQueue` adalah value type tanpa lock.** Thread-safety ditangani di satu tempat, yaitu serial queue milik `ChatService`. Write yang gagal dikembalikan ke depan antrian tanpa memperhitungkan kapasitas, karena pesan itu sudah dihitung saat masuk.
- **`StarscreamTransport` membuat socket baru setiap kali connect** dan mengabaikan event dari socket lama, sehingga sisa state koneksi sebelumnya tidak ikut terbawa. Semua event dan completion dikirim di satu `callbackQueue` milik pemanggil.
- **Write callback Starscream tidak menjamin pesan terkirim.** Kalau socket sudah tertutup, Starscream membuang write tanpa memanggil completion. Transport menolak write lebih awal (`didWrite == false`) saat socket tidak terbuka. Pesan yang masih `.sending` saat koneksi putus akan dikembalikan ke antrian oleh `ChatService`.
- **`ConnectionManager` adalah state machine kecil** (`idle → connecting → connected → waitingToReconnect → …`, dan `disconnected` saat dihentikan manual). Ia tidak memakai lock. Semua panggilan, event transport, timer, dan update jaringan berjalan di satu serial queue.
- **Waktu dan jaringan di-inject.** `Scheduler` (produksi: `DispatchScheduler`, test: `ManualScheduler`) dan `NetworkMonitoring` membuat test reconnect deterministik tanpa `sleep`.
- **`NetworkMonitor` memakai `NWPathMonitor` (iOS 12+).** Saat jaringan kembali dan koneksi sedang menunggu reconnect, timer dibatalkan dan koneksi langsung dicoba lagi. Monitor dibuat ulang setiap `start()` karena `NWPathMonitor` yang sudah di-cancel tidak bisa di-start lagi.
- **Perpindahan ke background tidak ditangani khusus.** Kalau iOS memutus socket, alur reconnect biasa yang berjalan.
- **`ChatService` mengirim satu pesan dalam satu waktu.** Pesan berikutnya baru dikirim setelah write sebelumnya selesai, sehingga urutan terjaga. Kalau write gagal atau koneksi putus saat pesan sedang dikirim, pesan kembali ke depan antrian dengan status `.queued`. Write yang gagal juga dianggap tanda koneksi putus, sehingga memicu reconnect.
- **Semua state `ChatService` hidup di satu serial queue**, yang sama dengan queue milik transport, timer reconnect, dan `NetworkMonitor`. Callback juga dikirim di queue itu. ViewModel adalah satu-satunya titik yang pindah ke main thread.
- **Echo ditampilkan sebagai bubble masuk baru, bukan menggantikan bubble keluar.** Envelope yang kembali dari server, apa pun id-nya, dirender sebagai pesan masuk dengan id baru. Dengan begitu id di UI tidak pernah bentrok, dan demo kiri-kanan langsung jalan dengan echo server.
- **Semua nilai visual berasal dari token** (`ColorTokens`, `Typography`, `Spacing`, `Radius`). Warna dark mode memakai `UIColor { traitCollection in }` di iOS 13+, dengan fallback warna light di iOS 12.
- **`MiniChatTheme` hanya mengekspos `primary`.** Warna lain sudah ditetapkan oleh design system. Ini cukup untuk branding tanpa membuat kombinasi warna yang kontrasnya buruk.
- **Kontras teks (WCAG):** putih di atas `#2F6BFF` 4.5:1, teks masuk 16.3:1 (light) dan 12.5:1 (dark). `secondaryText` `#6B7280` di atas bubble masuk light hanya 4.24:1, jadi waktu dan status di dalam bubble memakai warna teks bubble itu sendiri. `secondaryText` hanya dipakai di atas background. Teks putih di banner amber light hanya 2.15:1, jadi ditambah token `bannerText`: gelap di light mode (8.65:1), putih di dark mode (5.02:1).
- **Banner memakai font footnote semibold yang tetap ikut Dynamic Type**, lewat `UIFontMetrics`, karena `preferredFont` tidak punya opsi ketebalan.
- **Satu `MessageBubbleCell` untuk dua arah.** Cell menyimpan dua set constraint, outgoing (menempel kanan) dan incoming (menempel kiri), lalu mengaktifkan salah satunya saat `configure`. Lebar bubble dibatasi maksimal 75% lebar konten, dan tingginya mengikuti Auto Layout (`automaticDimension`).
- **Input bar tumbuh lewat intrinsic size `UITextView`.** Selama isinya muat, scroll dimatikan sehingga tinggi mengikuti isi. Lewat 5 baris, scroll dinyalakan dan tinggi dikunci. Tinggi baris dihitung dari `ascender - descender + leading`, karena `font.lineHeight` tidak memasukkan leading yang dipakai `UITextView`. Batasnya dihitung ulang saat ukuran Dynamic Type berubah.
- **Input bar adalah `inputAccessoryView`, bukan view yang ditempel ke bawah dengan constraint** (menyimpang dari PRD). Dengan constraint, saat keyboard ditarik turun secara interaktif input bar tertinggal dan muncul celah, karena notifikasi keyboard baru datang setelah jari dilepas. Sebagai accessory view, UIKit menggerakkan bar bersama keyboard, dan bar tetap tampil di bawah saat keyboard tertutup.
- **Keyboard ditangani lewat notifikasi, hanya untuk inset tabel.** `KeyboardObserver` mendengarkan `keyboardWillChangeFrame` dan `keyboardWillHide`, lalu selalu memakai frame akhir keyboard (yang sudah termasuk input bar). Frame dikonversi dari koordinat layar ke koordinat `view` (benar juga untuk iPad split view dan form sheet). Tinggi overlap, durasi, dan curve animasinya dipakai untuk mengatur `contentInset` tabel. Observer berbasis block disimpan sebagai token dan dilepas di `deinit`.
- **Binding MVVM berbasis closure, tanpa Combine.** `ChatViewModel` mengirim `Update` granular (`insertedRow`, `updatedRow`, `banner`, `sendEnabled`) lewat satu closure `onUpdate`. Tabel memakai `insertRows`/`reloadRows`, bukan `reloadData`. Callback `ChatService` dipindah ke main thread sekali saja di ViewModel.
- **Core diakses UI lewat access level `package` (Swift 5.9).** Tipe seperti `ChatService` dan `ChatMessage` terlihat oleh target `MiniChatSDK`, tapi tidak oleh aplikasi pemakai.
- **Auto-scroll hanya jika user sudah dekat bagian bawah (≤ 80pt) atau pesan dikirim user sendiri.** Scroll dijalankan di completion `performBatchUpdates`, karena sebelum itu `contentSize` masih memakai `estimatedRowHeight` untuk baris baru dan scroll berhenti terlalu cepat.
- **Banner koneksi:** "Menghubungkan…" saat pertama kali connect, "Terputus — mencoba lagi dalam N dtk" (tanpa countdown) saat menunggu, "Terputus — menghubungkan ulang…" saat mencoba lagi setelah putus, lalu "Terhubung" selama 1,5 detik sebelum disembunyikan. Setiap perubahan dibacakan VoiceOver lewat announcement.
- **Public API hanya `MiniChat`, `MiniChatConfiguration`, `MiniChatTheme`, dan `ReconnectPolicy`.** `ReconnectPolicy` diekspos lewat `public typealias`, sehingga aplikasi cukup `import MiniChatSDK`. Sudah dicek dengan package klien terpisah: API publik bisa di-compile, sedangkan `ChatService`, `ChatMessage`, `ChatViewController`, dan `ColorTokens` tidak terlihat.
- **`makeChatViewController()` mengembalikan view controller biasa, tanpa navigation controller.** Host app yang memutuskan mau di-push atau di-present. Koneksi dibuka saat view dimuat dan ditutup saat view controller dilepas. Memanggilnya sebelum `configure` akan menghentikan aplikasi lewat `preconditionFailure` dengan pesan yang jelas. `configure` yang dipanggil ulang hanya berlaku untuk layar yang dibuat setelahnya.
- **Batas waktu connect 5 detik di `StarscreamTransport`.** Kalau server mati (koneksi ditolak), `NWConnection` masuk state `.waiting`. Starscream 4.0.8 mengabaikan state itu dan tidak mengirim event apa pun, sehingga tanpa batas waktu koneksi tertahan di "Menghubungkan…" selamanya. Masalah ini ketemu saat diuji dengan server lokal yang dimatikan.
- **`.xcodeproj` Example tidak di-commit.** Dibuat ulang dengan `xcodegen generate`.
- **Example app memakai deployment target iOS 15.0, sedangkan package tetap iOS 12.0.** Xcode 27 menolak target aplikasi di bawah iOS 15. Package-nya sendiri tetap mendukung iOS 12.

## Batasan yang Diketahui

- **Riwayat dan antrian hanya di memori.** Menutup layar chat atau aplikasi menghapus riwayat dan pesan yang belum terkirim.
- **"Terkirim" berarti write ke socket selesai**, bukan diterima server. Tanpa ack dari server, pesan bisa hilang kalau koneksi putus tepat setelah write.
- **Tidak ada heartbeat/ping.** Koneksi yang mati tanpa close frame (misalnya jaringan hilang diam-diam) baru terdeteksi saat write gagal, saat OS menutup socket, atau saat `NetworkMonitor` melihat perubahan jaringan.
- **Pesan yang dibuang karena antrian penuh tidak dikirim ulang.** Statusnya "Gagal" dan tidak ada tombol retry.
- **Tidak diuji di iOS 12 sungguhan.** Xcode versi baru tidak menyediakan simulator iOS 12. Kompatibilitas dijaga lewat deployment target 12.0, pengecekan `#available`, dan build yang sukses.
- **UI tidak punya test otomatis.** `ChatViewModelTests` dilewati karena butuh target test di simulator iOS (import UIKit). UI diuji manual lewat Example app.
- **Teks UI berbahasa Indonesia dan di-hardcode**, belum lewat localization.

## Kalau Punya Waktu Lebih

- Persistensi riwayat dan outbox (Core Data atau SQLite).
- Pindah ke `URLSessionWebSocketTask` saat minimum iOS 13, lalu hapus dependency Starscream. Cukup implementasi baru dari `WebSocketTransport`.
- Heartbeat/ping untuk mendeteksi koneksi mati lebih cepat.
- Ack dari server sebagai tanda terkirim, menggantikan write callback.
- Tombol retry untuk pesan yang gagal.
- Pagination riwayat.
- UI test dan snapshot test, termasuk `ChatViewModelTests`.
- Diffable Data Source (iOS 13+).
- Localization.
- Theming lebih lengkap (font, warna bubble masuk).
- CI dengan GitHub Actions untuk build dan test.
