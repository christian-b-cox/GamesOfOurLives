import Crypto
import Foundation

enum ContentHash {
  /// SHA-256 as lowercase hex, the form `PlatformFileInfo.contentHash` uses.
  static func sha256(_ data: Data) -> String {
    SHA256.hash(data: data)
      .map { byte in
        let hex = String(byte, radix: 16)
        return byte < 16 ? "0" + hex : hex
      }
      .joined()
  }
}
