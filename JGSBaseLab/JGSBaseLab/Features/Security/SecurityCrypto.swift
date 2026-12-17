//
//  SecurityCrypto.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:33.
//  Modified by 梅继高 on 2026/12/17 00:40.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：安全模块加解密、摘要、编码与临时文件往返辅助实现。
//

import Foundation
import JGSourceBase

// MARK: - AES

enum SecurityAESVariant: Int {
    case aes128 = 0
    case aes256 = 1

    var keyLength: Int { self == .aes128 ? 16 : 32 }
    var displayName: String { self == .aes128 ? "AES-128" : "AES-256" }
}

enum SecurityAESCrypto {

    /// `NSData+JGSAES` asserts `key.length == keyLength`; every call must be validated before reaching the library.
    static func isValidKey(_ key: String, variant: SecurityAESVariant) -> Bool {
        let length = variant.keyLength
        return key.count == length && key.utf8.count == length
    }

    /// Empty IV is valid: the library zero-fills a 16-byte IV for CBC/PKCS7.
    static func isValidIV(_ iv: String) -> Bool {
        iv.isEmpty || (iv.count == 16 && iv.utf8.count == 16)
    }

    static func encryptString(_ plaintext: String, variant: SecurityAESVariant, key: String, iv: String) -> String? {
        guard !plaintext.isEmpty, isValidKey(key, variant: variant), isValidIV(iv) else { return nil }
        let aes = JGSAESEncryption()
        let ivValue: String? = iv.isEmpty ? nil : iv
        switch variant {
        case .aes128:
            return aes.aes128EncryptString(plaintext, key: key, iv: ivValue)
        case .aes256:
            return aes.aes256EncryptString(plaintext, key: key, iv: ivValue)
        }
    }

    static func decryptString(_ ciphertext: String, variant: SecurityAESVariant, key: String, iv: String) -> String? {
        guard !ciphertext.isEmpty, isValidKey(key, variant: variant), isValidIV(iv) else { return nil }
        let aes = JGSAESEncryption()
        let ivValue: String? = iv.isEmpty ? nil : iv
        switch variant {
        case .aes128:
            return aes.aes128DecryptString(ciphertext, key: key, iv: ivValue)
        case .aes256:
            return aes.aes256DecryptString(ciphertext, key: key, iv: ivValue)
        }
    }

    static func encryptData(_ data: Data, variant: SecurityAESVariant, key: String, iv: String) -> Data? {
        guard isValidKey(key, variant: variant), isValidIV(iv) else { return nil }
        let aes = JGSAESEncryption()
        let ivValue: String? = iv.isEmpty ? nil : iv
        switch variant {
        case .aes128:
            return aes.aes128EncryptData(data, key: key, iv: ivValue)
        case .aes256:
            return aes.aes256EncryptData(data, key: key, iv: ivValue)
        }
    }

    static func decryptData(_ data: Data, variant: SecurityAESVariant, key: String, iv: String) -> Data? {
        guard isValidKey(key, variant: variant), isValidIV(iv) else { return nil }
        let aes = JGSAESEncryption()
        let ivValue: String? = iv.isEmpty ? nil : iv
        switch variant {
        case .aes128:
            return aes.aes128DecryptData(data, key: key, iv: ivValue)
        case .aes256:
            return aes.aes256DecryptData(data, key: key, iv: ivValue)
        }
    }
}

// MARK: - AES Temp File Round Trip

struct SecurityAESFileRoundTrip {
    let plaintextFileName: String
    let ciphertextFileName: String
    let decryptedFileName: String
    let plaintextBytes: Int
    let ciphertextBytes: Int
    let decryptedBytes: Int
    let encryptedBase64: String?
    let encryptedHex: String?
    let decryptedText: String?
    let didEncrypt: Bool
    let didDecrypt: Bool
    let contentMatches: Bool
    let allTemporaryFilesRemoved: Bool
}

/// Sandbox-only file demo: write temp text file → encrypt to file → decrypt to file → read back → clean up.
enum SecurityAESFileProcessor {

    static func roundTrip(
        plaintext: String,
        variant: SecurityAESVariant,
        key: String,
        iv: String,
        directory: URL? = nil,
        filePrefix: String = "jgslab_aes"
    ) -> SecurityAESFileRoundTrip {
        let fileManager = FileManager.default
        let baseDirectory = directory ?? fileManager.temporaryDirectory
        let token = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(12))
        let plainURL = baseDirectory.appendingPathComponent("\(filePrefix)_\(token).txt")
        let cipherURL = baseDirectory.appendingPathComponent("\(filePrefix)_\(token).enc")
        let decryptedURL = baseDirectory.appendingPathComponent("\(filePrefix)_\(token).dec")

        let originalData = Data(plaintext.utf8)
        var cipherData: Data?
        var decryptedData: Data?
        var decryptedText: String?
        var didEncrypt = false
        var didDecrypt = false
        var contentMatches = false

        if !plaintext.isEmpty,
           SecurityAESCrypto.isValidKey(key, variant: variant),
           SecurityAESCrypto.isValidIV(iv) {
            do {
                try originalData.write(to: plainURL, options: .atomic)

                let encrypted: Data?
                if variant == .aes128 {
                    encrypted = JGSEncryption.aes128EncryptData(withFile: plainURL.path, key: key, iv: iv)
                } else {
                    encrypted = JGSEncryption.aes256EncryptData(withFile: plainURL.path, key: key, iv: iv)
                }

                if let encrypted, !encrypted.isEmpty {
                    didEncrypt = true
                    cipherData = encrypted
                    try encrypted.write(to: cipherURL, options: .atomic)

                    let decrypted: Data?
                    if variant == .aes128 {
                        decrypted = JGSEncryption.aes128DecryptData(withFile: cipherURL.path, key: key, iv: iv)
                    } else {
                        decrypted = JGSEncryption.aes256DecryptData(withFile: cipherURL.path, key: key, iv: iv)
                    }

                    if let decrypted {
                        didDecrypt = true
                        decryptedData = decrypted
                        try decrypted.write(to: decryptedURL, options: .atomic)
                        if let readBack = try? Data(contentsOf: decryptedURL) {
                            contentMatches = readBack == originalData
                            decryptedText = String(data: readBack, encoding: .utf8)
                        }
                    }
                }
            } catch {
                // Partial results are reported through the flags below; files are always cleaned up.
            }
        }

        try? fileManager.removeItem(at: plainURL)
        try? fileManager.removeItem(at: cipherURL)
        try? fileManager.removeItem(at: decryptedURL)
        let allRemoved = !fileManager.fileExists(atPath: plainURL.path)
            && !fileManager.fileExists(atPath: cipherURL.path)
            && !fileManager.fileExists(atPath: decryptedURL.path)

        return SecurityAESFileRoundTrip(
            plaintextFileName: plainURL.lastPathComponent,
            ciphertextFileName: cipherURL.lastPathComponent,
            decryptedFileName: decryptedURL.lastPathComponent,
            plaintextBytes: originalData.count,
            ciphertextBytes: cipherData?.count ?? 0,
            decryptedBytes: decryptedData?.count ?? 0,
            encryptedBase64: cipherData?.jg_base64EncodeString,
            encryptedHex: cipherData?.jg_hex,
            decryptedText: decryptedText,
            didEncrypt: didEncrypt,
            didDecrypt: didDecrypt,
            contentMatches: contentMatches,
            allTemporaryFilesRemoved: allRemoved
        )
    }
}

// MARK: - RSA

enum SecurityRSASupport {

    static let maxPlaintextBytes = SecurityDemoKeys.rsaMaxPlaintextBytes

    static func encrypt(_ plaintext: String, publicKey: String) -> String {
        JGSRSAEncryption.encryptString(plaintext, publicKey: publicKey)
    }

    static func decrypt(_ ciphertext: String, privateKey: String) -> String {
        JGSRSAEncryption.decryptString(ciphertext, privateKey: privateKey)
    }

    static func sign(
        _ text: String,
        privateKey: String,
        digest: JGSRSASignatureDigest,
        algorithm: SecKeyAlgorithm
    ) -> String {
        JGSRSAEncryption.signatureString(text, privateKey: privateKey, digest: digest, algorithm: algorithm)
    }

    static func verify(
        signature: String,
        origin: String,
        publicKey: String,
        digest: JGSRSASignatureDigest,
        algorithm: SecKeyAlgorithm
    ) -> Bool {
        JGSRSAEncryption.verifySignature(
            signature,
            originString: origin,
            publicKey: publicKey,
            digest: digest,
            algorithm: algorithm
        )
    }

    /// Replaces the last Unicode scalar with a different character (used by "篡改一位后验签").
    static func tamperedText(_ text: String) -> String {
        guard !text.isEmpty else { return "A" }
        var scalars = Array(text.unicodeScalars)
        let last = scalars[scalars.count - 1]
        scalars[scalars.count - 1] = last == "A" ? "B" : "A"
        return String(String.UnicodeScalarView(scalars))
    }

    /// Changes one Base64 character in the middle so the decoded signature bytes differ.
    static func tamperedSignature(_ signature: String) -> String {
        guard !signature.isEmpty else { return "" }
        var characters = Array(signature)
        let index = characters.count / 2
        let original = characters[index]
        characters[index] = original == "A" ? "B" : "A"
        return String(characters)
    }
}

// MARK: - Integrity Check Support

enum SecurityIntegritySupport {

    static let recordFileName = "JGSAppIntegrityCheckFile.json"
    private static let saltBaseName = "JGSAppIntegrityCheckFile"

    static func recordURL(in bundle: Bundle = .main) -> URL? {
        let fileManager = FileManager.default
        if let url = bundle.url(forResource: recordFileName, withExtension: nil),
           fileManager.fileExists(atPath: url.path) {
            return url
        }
        let fallback = bundle.bundleURL.appendingPathComponent(recordFileName)
        return fileManager.fileExists(atPath: fallback.path) ? fallback : nil
    }

    static func recordExists(in bundle: Bundle = .main) -> Bool {
        recordURL(in: bundle) != nil
    }

    /// Reads the record file written by `JGSIntegrityCheckRecordResourcesHash.sh` (documented inverse steps) to count items.
    /// Returns nil when the record file is missing or cannot be decoded; callers should treat nil as unknown.
    static func recordedEntryCount(in bundle: Bundle = .main) -> Int? {
        guard let url = recordURL(in: bundle),
              let raw = try? Data(contentsOf: url),
              let content = String(data: raw, encoding: .utf8) else {
            return nil
        }
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        let saltBase = Data(saltBaseName.utf8).jg_base64EncodeString
        let saltReverse = String(saltBase.reversed())
        let headerSalt = Data(saltBase.utf8).jg_sha256
        let tailSalt = Data(saltReverse.utf8).jg_sha256

        guard trimmed.count > headerSalt.count + tailSalt.count,
              trimmed.hasPrefix(headerSalt),
              trimmed.hasSuffix(tailSalt) else {
            return nil
        }
        let start = trimmed.index(trimmed.startIndex, offsetBy: headerSalt.count)
        let end = trimmed.index(trimmed.endIndex, offsetBy: -tailSalt.count)
        let reversedContent = String(trimmed[start..<end].reversed())
        guard let jsonData = Data(reversedContent.utf8).jg_base64DecodeData,
              let object = try? JSONSerialization.jsonObject(with: jsonData),
              let dictionary = object as? [String: Any] else {
            return nil
        }
        return dictionary.count
    }

    /// Flattens `unpassPlistInfo` into readable "key.path = value" lines.
    static func flattenPlistInfo(_ info: [String: Any]) -> [String] {
        var lines: [String] = []
        func walk(_ value: Any, path: String) {
            if let dictionary = value as? [String: Any] {
                if dictionary.isEmpty {
                    lines.append(path.isEmpty ? "{}" : "\(path) = {}")
                    return
                }
                for key in dictionary.keys.sorted() {
                    if let item = dictionary[key] {
                        walk(item, path: path.isEmpty ? key : "\(path).\(key)")
                    }
                }
            } else if let array = value as? [Any] {
                if array.isEmpty {
                    lines.append(path.isEmpty ? "[]" : "\(path) = []")
                    return
                }
                for (index, item) in array.enumerated() {
                    walk(item, path: "\(path)[\(index)]")
                }
            } else {
                lines.append(path.isEmpty ? "\(value)" : "\(path) = \(value)")
            }
        }
        for key in info.keys.sorted() {
            if let value = info[key] {
                walk(value, path: key)
            }
        }
        return lines
    }

    static func configValueText(_ values: [String]) -> String {
        guard !values.isEmpty else { return L10n.tr("s05.config.empty") }
        return values.joined(separator: L10n.tr("common.listSeparator"))
    }

    // MARK: - Black/White List Configuration (KVC)

    /// The ObjC header marks these properties as nonnull, but `shareInstance()` never initializes them
    /// (the ivars stay nil until assigned). Reading them through KVC keeps nil from being bridged into a
    /// non-optional Swift `[String]` and avoids a crash on first launch.
    static let configKeys: [String] = [
        "checkInfoPlistKeyBlacklist",
        "checkFileSubDirectoryWhitelist",
        "checkFileNameBlacklist",
        "checkFileDirectoryBlacklist",
        "checkFileExtesionBlacklist",
    ]

    static func configValues(
        forKey key: String,
        on instance: JGSIntegrityCheckResourcesHash = JGSIntegrityCheckResourcesHash.shareInstance()
    ) -> [String] {
        rawConfigValues(forKey: key, on: instance) ?? []
    }

    /// `nil` means the property has never been assigned (distinct from an empty array).
    static func rawConfigValues(
        forKey key: String,
        on instance: JGSIntegrityCheckResourcesHash = JGSIntegrityCheckResourcesHash.shareInstance()
    ) -> [String]? {
        instance.value(forKey: key) as? [String]
    }

    /// Passing `nil` restores the property to its original unset state.
    static func setConfigValues(
        _ values: [String]?,
        forKey key: String,
        on instance: JGSIntegrityCheckResourcesHash = JGSIntegrityCheckResourcesHash.shareInstance()
    ) {
        instance.setValue(values, forKey: key)
    }
}
