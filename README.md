# MiniChatSDK

Swift Package (iOS 12+) berisi layar chat UIKit dan koneksi WebSocket dengan reconnect otomatis serta antrian pesan offline.

> Screenshot/GIF menyusul.

## Persyaratan

- Xcode (diuji dengan Xcode 27.2), deployment target iOS 12.0
- Node.js untuk server echo lokal
- XcodeGen untuk Example app

## Instalasi

_Menyusul._

## Cara Menjalankan

### Test

Core logic dites di macOS. `swift test` butuh XCTest dari Xcode, bukan Command Line Tools:

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
```

## Arsitektur

_Menyusul._

## Keputusan Desain

- **Package di root repo.** `Package.swift` berada di root repository agar bisa langsung dipakai lewat URL Git.
- **Dua target.** `MiniChatCore` hanya Foundation sehingga bisa dites dengan `swift test` di macOS. `MiniChatSDK` berisi UIKit dan public API.
- **File UIKit dibungkus `#if canImport(UIKit)`.** `swift test` di macOS tetap meng-compile semua target, termasuk `MiniChatSDK`. Tanpa guard ini build test di macOS gagal.
- **Starscream dipin `exact: "4.0.8"`.** `URLSessionWebSocketTask` baru ada di iOS 13. `Package.swift` Starscream 4.0.8 tidak membatasi platform minimum, jadi aman untuk iOS 12.
- **`.xcodeproj` Example tidak di-commit.** Dibuat ulang dengan `xcodegen generate`.

## Batasan yang Diketahui

_Menyusul._

## Kalau Punya Waktu Lebih

_Menyusul._
