//
//  SecurityCases.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:11.
//  Modified by 梅继高 on 2026/12/17 20:01.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：安全 Tab 自动验证用例（SEC-01 ~ SEC-17）。
//

import Foundation
import UIKit
import JGSourceBase

/// Verification cases for the Security tab (PRD Appendix A.3, SEC-01 ~ SEC-17).
enum SecurityCases {

    // MARK: - Fixtures (test-only, never logged)

    private static let fixedPlaintext = "JGSourceBase AES demo"
    private static let key128 = "JGSAESKey16Chars"
    private static let key256 = "JGSAESKey16Chars0123456789ABCDEF"
    private static let wrongKey128 = "JGSAESKey16Charz"
    private static let wrongKey256 = "JGSAESKey16Chars0123456789ABCDEG"
    private static let iv = "1234567890123456"

    private static let sha256Empty = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
    private static let sha256ABC = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"

    // MARK: - Cases

    static let all: [VerificationCase] = [
        VerificationCase(
            id: "SEC-01",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-01.title",
            purposeKey: "case.SEC-01.purpose",
            expectedKey: "case.SEC-01.expected",
            pageID: "S01",
            timeout: 10,
            run: runSEC01
        ),
        VerificationCase(
            id: "SEC-02",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-02.title",
            purposeKey: "case.SEC-02.purpose",
            expectedKey: "case.SEC-02.expected",
            pageID: "S01",
            timeout: 10,
            run: runSEC02
        ),
        VerificationCase(
            id: "SEC-03",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-03.title",
            purposeKey: "case.SEC-03.purpose",
            expectedKey: "case.SEC-03.expected",
            pageID: "S01",
            timeout: 10,
            run: runSEC03
        ),
        VerificationCase(
            id: "SEC-04",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-04.title",
            purposeKey: "case.SEC-04.purpose",
            expectedKey: "case.SEC-04.expected",
            pageID: "S01",
            timeout: 10,
            run: runSEC04
        ),
        VerificationCase(
            id: "SEC-05",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-05.title",
            purposeKey: "case.SEC-05.purpose",
            expectedKey: "case.SEC-05.expected",
            pageID: "S01",
            timeout: 10,
            run: runSEC05
        ),
        VerificationCase(
            id: "SEC-06",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-06.title",
            purposeKey: "case.SEC-06.purpose",
            expectedKey: "case.SEC-06.expected",
            pageID: "S01",
            timeout: 10,
            run: runSEC06
        ),
        VerificationCase(
            id: "SEC-07",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-07.title",
            purposeKey: "case.SEC-07.purpose",
            expectedKey: "case.SEC-07.expected",
            pageID: "S02",
            timeout: 10,
            run: runSEC07
        ),
        VerificationCase(
            id: "SEC-08",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-08.title",
            purposeKey: "case.SEC-08.purpose",
            expectedKey: "case.SEC-08.expected",
            pageID: "S02",
            timeout: 10,
            run: runSEC08
        ),
        VerificationCase(
            id: "SEC-09",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-09.title",
            purposeKey: "case.SEC-09.purpose",
            expectedKey: "case.SEC-09.expected",
            pageID: "S03",
            timeout: 10,
            run: runSEC09
        ),
        VerificationCase(
            id: "SEC-10",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-10.title",
            purposeKey: "case.SEC-10.purpose",
            expectedKey: "case.SEC-10.expected",
            pageID: "S03",
            timeout: 10,
            run: runSEC10
        ),
        VerificationCase(
            id: "SEC-11",
            group: .security,
            type: .manual,
            titleKey: "case.SEC-11.title",
            purposeKey: "case.SEC-11.purpose",
            expectedKey: "case.SEC-11.expected",
            pageID: "S04",
            timeout: 10,
            run: nil
        ),
        VerificationCase(
            id: "SEC-12",
            group: .security,
            type: .manual,
            titleKey: "case.SEC-12.title",
            purposeKey: "case.SEC-12.purpose",
            expectedKey: "case.SEC-12.expected",
            pageID: "S04",
            timeout: 10,
            run: nil
        ),
        VerificationCase(
            id: "SEC-13",
            group: .security,
            type: .manual,
            titleKey: "case.SEC-13.title",
            purposeKey: "case.SEC-13.purpose",
            expectedKey: "case.SEC-13.expected",
            pageID: "S04",
            timeout: 10,
            run: nil
        ),
        VerificationCase(
            id: "SEC-14",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-14.title",
            purposeKey: "case.SEC-14.purpose",
            expectedKey: "case.SEC-14.expected",
            pageID: "S04",
            timeout: 10,
            run: runSEC14
        ),
        VerificationCase(
            id: "SEC-15",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-15.title",
            purposeKey: "case.SEC-15.purpose",
            expectedKey: "case.SEC-15.expected",
            pageID: "S05",
            timeout: 10,
            run: runSEC15
        ),
        VerificationCase(
            id: "SEC-16",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-16.title",
            purposeKey: "case.SEC-16.purpose",
            expectedKey: "case.SEC-16.expected",
            pageID: "S05",
            timeout: 10,
            run: runSEC16
        ),
        VerificationCase(
            id: "SEC-17",
            group: .security,
            type: .automated,
            titleKey: "case.SEC-17.title",
            purposeKey: "case.SEC-17.purpose",
            expectedKey: "case.SEC-17.expected",
            pageID: "S05",
            timeout: 10,
            run: runSEC17
        ),
    ]

    // MARK: - Outcome Helpers

    private static func makePassed(_ id: String, _ args: [CVarArg], actual: String) -> VerificationOutcome {
        VerificationOutcome(
            status: .passed,
            message: L10n.tr("case.\(id).pass", args),
            actual: actual
        )
    }

    private static func makeFailed(_ id: String, _ reason: String, actual: String? = nil) -> VerificationOutcome {
        VerificationOutcome(
            status: .failed,
            message: L10n.tr("case.\(id).fail", [reason]),
            actual: actual ?? reason
        )
    }

    private static func makeSkipped(_ id: String, reasonKey: String) -> VerificationOutcome {
        let reason = L10n.tr(reasonKey)
        return VerificationOutcome(
            status: .skipped,
            message: L10n.tr("case.\(id).skipped", [reason]),
            actual: reason
        )
    }

    // MARK: - SEC-01 ~ SEC-06 (AES, S01)

    private static func runSEC01() throws -> VerificationOutcome {
        let id = "SEC-01"
        let plaintext = fixedPlaintext
        guard let cipher = SecurityAESCrypto.encryptString(plaintext, variant: .aes128, key: key128, iv: iv) else {
            return makeFailed(id, "encrypt -> nil", actual: "encrypt=nil; keyLength=\(key128.count); ivLength=\(iv.count)")
        }
        let decrypted = SecurityAESCrypto.decryptString(cipher, variant: .aes128, key: key128, iv: iv)
        let cipherIsNotPlaintext = !cipher.isEmpty && cipher != plaintext
        let roundTrip = decrypted == plaintext
        let actual = "cipherLength=\(cipher.count); cipherDiffersFromPlaintext=\(cipherIsNotPlaintext); roundTrip=\(roundTrip)"
        guard cipherIsNotPlaintext, roundTrip else {
            let reason = cipherIsNotPlaintext ? "roundTripMismatch" : "cipherEqualsPlaintextOrEmpty"
            return makeFailed(id, reason, actual: actual)
        }
        return makePassed(id, [String(cipher.count)], actual: actual)
    }

    private static func runSEC02() throws -> VerificationOutcome {
        let id = "SEC-02"
        let plaintext = fixedPlaintext
        guard let cipher = SecurityAESCrypto.encryptString(plaintext, variant: .aes256, key: key256, iv: iv) else {
            return makeFailed(id, "encrypt -> nil", actual: "encrypt=nil; keyLength=\(key256.count); ivLength=\(iv.count)")
        }
        let decrypted = SecurityAESCrypto.decryptString(cipher, variant: .aes256, key: key256, iv: iv)
        let cipherIsNotPlaintext = !cipher.isEmpty && cipher != plaintext
        let roundTrip = decrypted == plaintext
        let actual = "cipherLength=\(cipher.count); cipherDiffersFromPlaintext=\(cipherIsNotPlaintext); roundTrip=\(roundTrip)"
        guard cipherIsNotPlaintext, roundTrip else {
            let reason = cipherIsNotPlaintext ? "roundTripMismatch" : "cipherEqualsPlaintextOrEmpty"
            return makeFailed(id, reason, actual: actual)
        }
        return makePassed(id, [String(cipher.count)], actual: actual)
    }

    private static func runSEC03() throws -> VerificationOutcome {
        let id = "SEC-03"
        let plainData = Data("JGSourceBase AES-128 Data 🚀".utf8)
        guard let cipherData = SecurityAESCrypto.encryptData(plainData, variant: .aes128, key: key128, iv: iv) else {
            return makeFailed(id, "encryptData -> nil", actual: "encryptData=nil; plainBytes=\(plainData.count)")
        }
        let decrypted = SecurityAESCrypto.decryptData(cipherData, variant: .aes128, key: key128, iv: iv)
        let cipherDiffers = !cipherData.isEmpty && cipherData != plainData
        let roundTrip = decrypted == plainData
        let actual = "plainBytes=\(plainData.count); cipherBytes=\(cipherData.count); cipherDiffers=\(cipherDiffers); roundTrip=\(roundTrip)"
        guard cipherDiffers, roundTrip else {
            return makeFailed(id, cipherDiffers ? "roundTripMismatch" : "cipherEqualsPlainDataOrEmpty", actual: actual)
        }
        return makePassed(id, [String(plainData.count), String(cipherData.count)], actual: actual)
    }

    private static func runSEC04() throws -> VerificationOutcome {
        let id = "SEC-04"
        var binary = Data([0x00, 0xFF, 0x00, 0x80, 0x7F])
        binary.append(Data("JGSourceBase AES-256 binary".utf8))
        binary.append(contentsOf: [0x00, 0xFF, 0xFE, 0x00])

        guard let cipherData = SecurityAESCrypto.encryptData(binary, variant: .aes256, key: key256, iv: iv) else {
            return makeFailed(id, "encryptData -> nil", actual: "encryptData=nil; plainBytes=\(binary.count)")
        }
        let decrypted = SecurityAESCrypto.decryptData(cipherData, variant: .aes256, key: key256, iv: iv)
        let cipherDiffers = !cipherData.isEmpty && cipherData != binary
        let roundTrip = decrypted == binary
        let actual = "plainBytes=\(binary.count); cipherBytes=\(cipherData.count); containsZeroAndFF=true; cipherDiffers=\(cipherDiffers); roundTrip=\(roundTrip)"
        guard cipherDiffers, roundTrip else {
            return makeFailed(id, cipherDiffers ? "roundTripMismatch" : "cipherEqualsPlainDataOrEmpty", actual: actual)
        }
        return makePassed(id, [String(binary.count), String(cipherData.count)], actual: actual)
    }

    private static func runSEC05() throws -> VerificationOutcome {
        let id = "SEC-05"
        let plaintext = fixedPlaintext
        var failures: [String] = []

        // (1) AES-128 wrong key + tampered ciphertext must not restore the plaintext.
        if let cipher128 = SecurityAESCrypto.encryptString(plaintext, variant: .aes128, key: key128, iv: iv) {
            let wrongKeyResult = SecurityAESCrypto.decryptString(cipher128, variant: .aes128, key: wrongKey128, iv: iv)
            if wrongKeyResult == plaintext {
                failures.append("aes128WrongKeyRestoredPlaintext")
            }
            let tamperedCipher = SecurityRSASupport.tamperedSignature(cipher128)
            let tamperedResult = SecurityAESCrypto.decryptString(tamperedCipher, variant: .aes128, key: key128, iv: iv)
            if tamperedResult == plaintext {
                failures.append("aes128TamperedCipherRestoredPlaintext")
            }
        } else {
            failures.append("aes128EncryptNil")
        }

        // (2) AES-256 wrong key must not restore the plaintext.
        if let cipher256 = SecurityAESCrypto.encryptString(plaintext, variant: .aes256, key: key256, iv: iv) {
            let wrongKeyResult = SecurityAESCrypto.decryptString(cipher256, variant: .aes256, key: wrongKey256, iv: iv)
            if wrongKeyResult == plaintext {
                failures.append("aes256WrongKeyRestoredPlaintext")
            }
        } else {
            failures.append("aes256EncryptNil")
        }

        // (3) Empty IV: the library zero-fills a 16-byte IV, call must not crash and should round-trip.
        var emptyIVRoundTrip = false
        if let emptyIVCipher = SecurityAESCrypto.encryptString(plaintext, variant: .aes128, key: key128, iv: "") {
            let decrypted = SecurityAESCrypto.decryptString(emptyIVCipher, variant: .aes128, key: key128, iv: "")
            emptyIVRoundTrip = decrypted == plaintext
        }
        if !emptyIVRoundTrip {
            failures.append("emptyIVRoundTripFailed")
        }

        let actual = "wrongKeyRejected=\(!failures.contains { $0.contains("WrongKey") }); tamperedRejected=\(!failures.contains("aes128TamperedCipherRestoredPlaintext")); emptyIVRoundTrip=\(emptyIVRoundTrip)"
        if failures.isEmpty {
            return makePassed(id, [], actual: actual)
        }
        return makeFailed(id, failures.joined(separator: "; "), actual: actual)
    }

    private static func runSEC06() throws -> VerificationOutcome {
        let id = "SEC-06"
        let fileManager = FileManager.default
        let plaintext = "JGSourceBase AES file round trip\n第二行 0123456789"
        let result128 = SecurityAESFileProcessor.roundTrip(
            plaintext: plaintext,
            variant: .aes128,
            key: key128,
            iv: iv
        )
        let result256 = SecurityAESFileProcessor.roundTrip(
            plaintext: plaintext,
            variant: .aes256,
            key: key256,
            iv: iv
        )

        func leftovers(of result: SecurityAESFileRoundTrip) -> [String] {
            let names = [result.plaintextFileName, result.ciphertextFileName, result.decryptedFileName]
            return names.filter { name in
                let url = fileManager.temporaryDirectory.appendingPathComponent(name)
                return fileManager.fileExists(atPath: url.path)
            }
        }

        let leftovers128 = leftovers(of: result128)
        let leftovers256 = leftovers(of: result256)
        let ok128 = result128.didEncrypt && result128.didDecrypt && result128.contentMatches
            && result128.allTemporaryFilesRemoved && leftovers128.isEmpty && result128.decryptedText == plaintext
        let ok256 = result256.didEncrypt && result256.didDecrypt && result256.contentMatches
            && result256.allTemporaryFilesRemoved && leftovers256.isEmpty && result256.decryptedText == plaintext

        let actual = "aes128(match=\(result128.contentMatches), cleaned=\(result128.allTemporaryFilesRemoved), plainBytes=\(result128.plaintextBytes), cipherBytes=\(result128.ciphertextBytes)); aes256(match=\(result256.contentMatches), cleaned=\(result256.allTemporaryFilesRemoved), plainBytes=\(result256.plaintextBytes), cipherBytes=\(result256.ciphertextBytes))"
        if ok128 && ok256 {
            return makePassed(id, [String(result128.plaintextBytes), String(result128.ciphertextBytes)], actual: actual)
        }
        var failures: [String] = []
        if !ok128 { failures.append("aes128(didEncrypt=\(result128.didEncrypt), didDecrypt=\(result128.didDecrypt), match=\(result128.contentMatches), leftovers=\(leftovers128.count))") }
        if !ok256 { failures.append("aes256(didEncrypt=\(result256.didEncrypt), didDecrypt=\(result256.didDecrypt), match=\(result256.contentMatches), leftovers=\(leftovers256.count))") }
        return makeFailed(id, failures.joined(separator: "; "), actual: actual)
    }

    // MARK: - SEC-07 ~ SEC-08 (RSA, S02)

    private static func runSEC07() throws -> VerificationOutcome {
        let id = "SEC-07"
        let plaintext = "JGSourceBase RSA demo"
        let publicKey = SecurityDemoKeys.rsaPublicKeyPEM
        let privateKey = SecurityDemoKeys.rsaPrivateKeyPEM

        let cipher = SecurityRSASupport.encrypt(plaintext, publicKey: publicKey)
        let decrypted = SecurityRSASupport.decrypt(cipher, privateKey: privateKey)
        let emptyEncrypt = SecurityRSASupport.encrypt("", publicKey: publicKey)
        let emptyDecrypt = SecurityRSASupport.decrypt("", privateKey: privateKey)
        let invalidEncrypt = SecurityRSASupport.encrypt(plaintext, publicKey: "not-a-valid-public-key")
        let invalidDecrypt = SecurityRSASupport.decrypt("not-a-valid-ciphertext", privateKey: "not-a-valid-private-key")

        var failures: [String] = []
        if plaintext.utf8.count > 100 { failures.append("fixtureTooLong") }
        if cipher.isEmpty { failures.append("encryptEmpty") }
        if decrypted != plaintext { failures.append("roundTripMismatch") }
        if !emptyEncrypt.isEmpty { failures.append("emptyEncryptNotEmpty") }
        if !emptyDecrypt.isEmpty { failures.append("emptyDecryptNotEmpty") }
        if !invalidEncrypt.isEmpty { failures.append("invalidPublicKeyNotEmpty") }
        if !invalidDecrypt.isEmpty { failures.append("invalidPrivateKeyNotEmpty") }

        let actual = "plainBytes=\(plaintext.utf8.count); cipherLength=\(cipher.count); roundTrip=\(decrypted == plaintext); emptyHandled=\(emptyEncrypt.isEmpty && emptyDecrypt.isEmpty); invalidKeyRejected=\(invalidEncrypt.isEmpty && invalidDecrypt.isEmpty)"
        if failures.isEmpty {
            return makePassed(id, [String(cipher.count)], actual: actual)
        }
        return makeFailed(id, failures.joined(separator: "; "), actual: actual)
    }

    private static func runSEC08() throws -> VerificationOutcome {
        let id = "SEC-08"
        let text = "JGSourceBase RSA signature demo"
        let publicKey = SecurityDemoKeys.rsaPublicKeyPEM
        let privateKey = SecurityDemoKeys.rsaPrivateKeyPEM
        let digest: JGSRSASignatureDigest = .SHA256
        let algorithm: SecKeyAlgorithm = .rsaSignatureMessagePKCS1v15SHA256

        let signature = SecurityRSASupport.sign(text, privateKey: privateKey, digest: digest, algorithm: algorithm)
        let verifiedOriginal = SecurityRSASupport.verify(
            signature: signature,
            origin: text,
            publicKey: publicKey,
            digest: digest,
            algorithm: algorithm
        )
        let tamperedText = SecurityRSASupport.tamperedText(text)
        let verifiedTamperedText = SecurityRSASupport.verify(
            signature: signature,
            origin: tamperedText,
            publicKey: publicKey,
            digest: digest,
            algorithm: algorithm
        )
        let tamperedSignature = SecurityRSASupport.tamperedSignature(signature)
        let verifiedTamperedSignature = SecurityRSASupport.verify(
            signature: tamperedSignature,
            origin: text,
            publicKey: publicKey,
            digest: digest,
            algorithm: algorithm
        )
        let emptySignature = SecurityRSASupport.sign("", privateKey: privateKey, digest: digest, algorithm: algorithm)
        let emptyVerify = SecurityRSASupport.verify(
            signature: "",
            origin: text,
            publicKey: publicKey,
            digest: digest,
            algorithm: algorithm
        )

        var failures: [String] = []
        if signature.isEmpty { failures.append("signatureEmpty") }
        if !verifiedOriginal { failures.append("verifyOriginalFailed") }
        if verifiedTamperedText { failures.append("tamperedTextStillVerified") }
        if verifiedTamperedSignature { failures.append("tamperedSignatureStillVerified") }
        if !emptySignature.isEmpty { failures.append("emptySignNotEmpty") }
        if emptyVerify { failures.append("emptySignatureVerified") }

        let actual = "signatureLength=\(signature.count); verifiedOriginal=\(verifiedOriginal); verifiedTamperedText=\(verifiedTamperedText); verifiedTamperedSignature=\(verifiedTamperedSignature)"
        if failures.isEmpty {
            return makePassed(id, [String(signature.count)], actual: actual)
        }
        return makeFailed(id, failures.joined(separator: "; "), actual: actual)
    }

    // MARK: - SEC-09 ~ SEC-10 (Hash / Base64, S03)

    private static func runSEC09() throws -> VerificationOutcome {
        let id = "SEC-09"
        let fileManager = FileManager.default
        var failures: [String] = []

        let digestEmpty = Data("".utf8).jg_sha256.lowercased()
        let digestABC = Data("abc".utf8).jg_sha256.lowercased()
        if digestEmpty != sha256Empty { failures.append("emptyVectorMismatch") }
        if digestABC != sha256ABC { failures.append("abcVectorMismatch") }
        if let stringDigest = "abc".jg_sha256?.lowercased(), stringDigest != sha256ABC {
            failures.append("stringApiVectorMismatch")
        }

        let content = Data("JGSourceBase SHA-256 file vector\n第二行 0123456789\n".utf8)
        let fileURL = fileManager.temporaryDirectory
            .appendingPathComponent("jgslab_sec09_\(UUID().uuidString.replacingOccurrences(of: "-", with: "")).txt")
        defer { try? fileManager.removeItem(at: fileURL) }

        var fileDigestMatched = false
        var fileDigestLength = 0
        do {
            try content.write(to: fileURL, options: .atomic)
            let dataDigest = content.jg_sha256.lowercased()
            let fileDigest = (JGSEncryption.sha256(withFile: fileURL.path) ?? "").lowercased()
            fileDigestLength = fileDigest.count
            fileDigestMatched = !fileDigest.isEmpty && fileDigest == dataDigest
            if !fileDigestMatched { failures.append("fileDigestMismatch") }
        } catch {
            failures.append("tempFileWriteFailed")
        }

        let actual = "vectors(empty=\(digestEmpty == sha256Empty), abc=\(digestABC == sha256ABC)); fileDigestMatched=\(fileDigestMatched); fileDigestLength=\(fileDigestLength)"
        if failures.isEmpty {
            return makePassed(id, [], actual: actual)
        }
        return makeFailed(id, failures.joined(separator: "; "), actual: actual)
    }

    private static func runSEC10() throws -> VerificationOutcome {
        let id = "SEC-10"
        var failures: [String] = []

        let text = "JGSourceBase 安全 Base64 🚀"
        let encoded = text.jg_base64EncodeString ?? ""
        let decoded = encoded.jg_base64DecodeString ?? ""
        let roundTrip = !encoded.isEmpty && decoded == text
        if !roundTrip { failures.append("stringRoundTripMismatch") }

        let stringVector = "abc".jg_base64EncodeString ?? ""
        let dataVector = Data("abc".utf8).jg_base64EncodeString
        let decodedVector = dataVector.jg_base64DecodeString ?? ""
        let vectorOK = stringVector == "YWJj" && dataVector == "YWJj" && decodedVector == "abc"
        if !vectorOK { failures.append("fixedVectorMismatch") }

        // Empty input: String API yields "" / "" (Data API returns non-optional ""), must not crash.
        let emptyEncoded = "".jg_base64EncodeString ?? ""
        let emptyDataEncoded = Data().jg_base64EncodeString
        let emptyDecoded = "".jg_base64DecodeString ?? ""
        let emptyOK = emptyEncoded.isEmpty && emptyDataEncoded.isEmpty && emptyDecoded.isEmpty
        if !emptyOK { failures.append("emptyInputMismatch") }

        let actual = "roundTrip=\(roundTrip); encodedLength=\(encoded.count); vectorOK=\(vectorOK); emptyOK=\(emptyOK)"
        if failures.isEmpty {
            return makePassed(id, [], actual: actual)
        }
        return makeFailed(id, failures.joined(separator: "; "), actual: actual)
    }

    // MARK: - SEC-14 (Security keyboard encrypted storage, S04)

    private static func runSEC14() throws -> VerificationOutcome {
        let id = "SEC-14"
        let field = UITextField(frame: CGRect(x: 0, y: 0, width: 240, height: 44))
        let keyboard = JGSSecurityKeyboard(textInput: field, title: nil)
        field.inputView = keyboard
        defer {
            field.inputView = nil
        }

        let sample = "JGSec2468"
        var failures: [String] = []

        // (1) Char-by-char mode flag round-trips through the keyboard instance.
        keyboard.aesEncryptInputCharByChar = true
        let charByCharEnabled = keyboard.aesEncryptInputCharByChar
        if !charByCharEnabled { failures.append("charByCharFlagNotEnabled") }

        // (2) Library encryption API: each character encrypted individually never yields the plaintext.
        var perCharCipherCount = 0
        for character in sample {
            let single = String(character)
            let cipher = keyboard.aesOperation(CCOperation(kCCEncrypt), text: single) ?? ""
            if cipher.isEmpty || cipher == single {
                failures.append("perCharCipherEmptyOrPlain")
                break
            }
            perCharCipherCount += 1
        }

        // (3) Whole input encrypted through the keyboard API must not contain the continuous plaintext.
        let wholeCipher = keyboard.aesOperation(CCOperation(kCCEncrypt), text: sample) ?? ""
        let wholeHidesPlaintext = !wholeCipher.isEmpty && wholeCipher != sample && !wholeCipher.contains(sample)
        if !wholeHidesPlaintext { failures.append("cipherContainsPlaintext") }

        // (4) Secure-entry masked storage in the text input never holds the continuous plaintext.
        field.isSecureTextEntry = true
        field.text = sample
        let storedText = field.text ?? ""
        let textMasked = !storedText.isEmpty && storedText != sample && !storedText.contains(sample)
        if !textMasked { failures.append("textStorageNotMasked") }

        // (5) Turning char-by-char encryption off restores normal (whole-input) encryption.
        keyboard.aesEncryptInputCharByChar = false
        let charByCharDisabled = !keyboard.aesEncryptInputCharByChar
        if !charByCharDisabled { failures.append("charByCharFlagNotDisabled") }
        let normalCipher = keyboard.aesOperation(CCOperation(kCCEncrypt), text: sample) ?? ""
        let normalHidesPlaintext = !normalCipher.isEmpty && normalCipher != sample && !normalCipher.contains(sample)
        if !normalHidesPlaintext { failures.append("normalCipherContainsPlaintext") }

        let actual = "charByCharOn=\(charByCharEnabled); perCharCipherCount=\(perCharCipherCount); wholeCipherLength=\(wholeCipher.count); textMasked=\(textMasked); charByCharOff=\(charByCharDisabled); normalCipherLength=\(normalCipher.count)"
        if failures.isEmpty {
            return makePassed(id, [String(perCharCipherCount), String(wholeCipher.count)], actual: actual)
        }
        return makeFailed(id, failures.joined(separator: "; "), actual: actual)
    }

    // MARK: - SEC-15 ~ SEC-17 (Integrity check, S05)

    private static func flattenPlistLines(_ info: [AnyHashable: Any]?) -> [String] {
        guard let info = info else { return [] }
        var dictionary: [String: Any] = [:]
        for (key, value) in info {
            if let stringKey = key as? String {
                dictionary[stringKey] = value
            } else {
                dictionary["\(key)"] = value
            }
        }
        return SecurityIntegritySupport.flattenPlistInfo(dictionary)
    }

    private final class IntegrityCheckBox: @unchecked Sendable {
        var finished = false
        var files: [String]?
        var plist: [AnyHashable: Any]?
    }

    private static func waitForIntegrityCheck(
        timeout: TimeInterval
    ) -> (files: [String]?, plist: [AnyHashable: Any]?)? {
        let box = IntegrityCheckBox()
        let completion: @Sendable ([String]?, [AnyHashable: Any]?) -> Void = { files, plistInfo in
            guard !box.finished else { return }
            box.finished = true
            box.files = files
            box.plist = plistInfo
        }
        JGSIntegrityCheckResourcesHash.shareInstance().checkAPPResourcesHash(completion)
        let deadline = Date().addingTimeInterval(timeout)
        while !box.finished && Date() < deadline {
            let next = min(deadline, Date().addingTimeInterval(0.02))
            RunLoop.current.run(until: next)
        }
        return box.finished ? (files: box.files, plist: box.plist) : nil
    }

    private static func runSEC15() throws -> VerificationOutcome {
        let id = "SEC-15"
        guard SecurityIntegritySupport.recordExists() else {
            return makeSkipped(id, reasonKey: "case.SEC-15.reasonNoRecord")
        }
        let recordedCount = SecurityIntegritySupport.recordedEntryCount()
        let countText = recordedCount.map { String($0) } ?? "unknown"

        guard let result = waitForIntegrityCheck(timeout: 6) else {
            return makeFailed(id, L10n.tr("case.SEC-15.reasonTimeout"), actual: "callback=timeout(6s); recordedEntries=\(countText)")
        }
        let files = result.files ?? []
        let plistLines = flattenPlistLines(result.plist)
        let actual = "recordedEntries=\(countText); unpassFiles=\(files.count); unpassPlistInfo=\(plistLines.count)"

        if files.isEmpty && plistLines.isEmpty {
            return makePassed(id, [countText], actual: actual)
        }
        let detail = "unpassFiles=[\(files.joined(separator: ", "))]; unpassPlistInfo=[\(plistLines.joined(separator: ", "))]"
        return makeFailed(id, detail, actual: actual)
    }

    private static func runSEC16() throws -> VerificationOutcome {
        // JGSIntegrityCheckResourcesHash only scans Bundle.main and offers no injection point for a copied
        // record/bundle, and modifying the production bundle is forbidden. Skip instead of faking a pass.
        makeSkipped("SEC-16", reasonKey: "case.SEC-16.reasonUnavailable")
    }

    private static func runSEC17() throws -> VerificationOutcome {
        let id = "SEC-17"
        let instance = JGSIntegrityCheckResourcesHash.shareInstance()
        let samples: [(key: String, values: [String])] = [
            ("checkFileNameBlacklist", ["jgslab.test"]),
            ("checkFileExtesionBlacklist", ["jgslabtest", "a.b"]),
            ("checkFileDirectoryBlacklist", ["jgslab_dir"]),
            ("checkFileSubDirectoryWhitelist", ["jgslab_sub"]),
            ("checkInfoPlistKeyBlacklist", ["JGSLabTestKey", "MinimumOSVersion"]),
        ]

        let originals: [(key: String, value: [String]?)] = samples.map { item in
            (key: item.key, value: SecurityIntegritySupport.rawConfigValues(forKey: item.key, on: instance))
        }
        defer {
            for item in originals {
                SecurityIntegritySupport.setConfigValues(item.value, forKey: item.key, on: instance)
            }
        }

        var failures: [String] = []
        for item in samples {
            let current = SecurityIntegritySupport.rawConfigValues(forKey: item.key, on: instance) ?? []
            let probe = item.values == current ? item.values + ["jgslab.probe"] : item.values
            SecurityIntegritySupport.setConfigValues(probe, forKey: item.key, on: instance)
            let readBack = SecurityIntegritySupport.rawConfigValues(forKey: item.key, on: instance) ?? []
            if readBack != probe {
                failures.append("\(item.key):mismatch")
                continue
            }
            SecurityIntegritySupport.setConfigValues([], forKey: item.key, on: instance)
            let emptyReadBack = SecurityIntegritySupport.rawConfigValues(forKey: item.key, on: instance) ?? []
            if !emptyReadBack.isEmpty {
                failures.append("\(item.key):emptyMismatch")
            }
            let original = originals.first { $0.key == item.key }?.value
            SecurityIntegritySupport.setConfigValues(original, forKey: item.key, on: instance)
        }

        // Verify original configuration restoration (including "never set" -> nil).
        var restoredCount = 0
        for item in originals {
            let restored = SecurityIntegritySupport.rawConfigValues(forKey: item.key, on: instance)
            if restored == item.value {
                restoredCount += 1
            } else {
                failures.append("\(item.key):restoreMismatch")
            }
        }

        let actual = "checkedKeys=\(samples.count); restored=\(restoredCount)/\(originals.count)"
        if failures.isEmpty {
            return makePassed(id, [String(samples.count)], actual: actual)
        }
        return makeFailed(id, failures.joined(separator: "; "), actual: actual)
    }
}
