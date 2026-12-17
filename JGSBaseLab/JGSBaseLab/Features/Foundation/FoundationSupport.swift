//
//  FoundationSupport.swift
//  JGSBaseLab
//
//  Created by 梅继高 on 2026/12/17 00:32.
//  Modified by 梅继高 on 2026/12/17 00:32.
//
//  Copyright © 2026 MeiJiGao. All rights reserved.
//
//  功能说明：基础模块文件辅助工具（文件信息、写入读取、MIME 类型与路径处理）。
//

import Foundation
import JGSourceBase

// MARK: - File Support

/// File helpers for B05 and BASE-15.
/// `JGSFileUtils` only provides MIME type lookup and plist/JSON sorting; everything else is
/// implemented with `FileManager` as noted in the page UI.
enum FoundationFileSupport {

    static var demoDirectoryURL: URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        return base.appendingPathComponent(FoundationDemo.demoDirectoryName, isDirectory: true)
    }

    static var demoFileURL: URL {
        demoDirectoryURL.appendingPathComponent(FoundationDemo.demoFilePrefix + "sample.txt")
    }

    static let demoInitialContent = "JGSBaseLab file demo line 1\n"
    static let demoAppendContent = "JGSBaseLab appended line 2\n"

    /// Creates `Caches/JGSBaseLabDemo` if needed and returns it.
    @discardableResult
    static func ensureDemoDirectory() throws -> URL {
        let directory = demoDirectoryURL
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
        return directory
    }

    static func writeText(_ text: String, to url: URL) throws {
        try text.write(to: url, atomically: true, encoding: .utf8)
    }

    static func readText(at url: URL) -> String? {
        try? String(contentsOf: url, encoding: .utf8)
    }

    /// Appends UTF-8 text; creates the file when it does not exist yet.
    static func appendText(_ text: String, to url: URL) throws {
        let manager = FileManager.default
        if !manager.fileExists(atPath: url.path) {
            manager.createFile(atPath: url.path, contents: nil, attributes: nil)
        }
        let handle = try FileHandle(forWritingTo: url)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: Data(text.utf8))
    }

    static func fileExists(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.path)
    }

    static func fileSize(_ url: URL) -> Int? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attributes[.size] as? NSNumber else { return nil }
        return size.intValue
    }

    static func listDirectory(_ url: URL) -> [String]? {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: url.path) else { return nil }
        return names.sorted()
    }

    /// Removes the file if present; returns whether the path is gone afterwards.
    @discardableResult
    static func remove(_ url: URL) -> Bool {
        if FileManager.default.fileExists(atPath: url.path) {
            try? FileManager.default.removeItem(at: url)
        }
        return !FileManager.default.fileExists(atPath: url.path)
    }
}

// MARK: - Log Buffer (application-side mirror)

/// One entry captured by `LabLogBuffer`.
struct LabLogEntry: Equatable {
    let date: Date
    let level: JGSLogLevel
    let file: String
    let function: String
    let line: Int
    /// Final message after mirroring `JGSLogger` truncation rules.
    let message: String
    let originalLength: Int
    let truncated: Bool
}

/// Application-side log buffer that mirrors `JGSLogger`'s filtering and truncation rules.
///
/// `JGSLogger` prints directly to the console (or NSLog) and keeps no in-memory history, so the
/// viewer on B05 relies on this buffer. Writes still go through the real `JGSLogD/I/W/E`
/// functions; the buffer only records what the logger would actually emit under its current
/// static configuration (mode / level / lengthLimit / truncating).
final class LabLogBuffer {

    static let shared = LabLogBuffer()
    static let didChangeNotification = Notification.Name("JGSLabLogBufferDidChange")
    static let defaultCapacity = 200

    private(set) var entries: [LabLogEntry] = []
    /// Maximum retained entries; oldest entries are dropped first.
    var capacity: Int = LabLogBuffer.defaultCapacity

    private init() {}

    /// Writes through the library logger and mirrors the output into the buffer.
    func log(level: JGSLogLevel, message: String, file: String = #file, function: String = #function, line: Int = #line) {
        switch level {
        case .debug:
            JGSLogD(message, filePath: file, funcName: function, lineNum: line)
        case .info:
            JGSLogI(message, filePath: file, funcName: function, lineNum: line)
        case .warn:
            JGSLogW(message, filePath: file, funcName: function, lineNum: line)
        case .error:
            JGSLogE(message, filePath: file, funcName: function, lineNum: line)
        @unknown default:
            JGSLog(message, level: level, filePath: file, funcName: function, lineNum: line)
        }
        appendMirrored(level: level, message: message, file: file, function: function, line: line)
    }

    /// Records an entry according to the current `JGSLogger` configuration. Returns `true` if appended.
    @discardableResult
    func appendMirrored(level: JGSLogLevel, message: String, file: String, function: String, line: Int, date: Date = Date()) -> Bool {
        // Mirror JGSLog: mode == .none -> no output; level below logger level -> no output.
        guard JGSLogger.mode != .none else { return false }
        guard level.rawValue >= JGSLogger.level.rawValue else { return false }

        let processed = Self.truncatedMessage(message, lengthLimit: JGSLogger.lengthLimit, truncating: JGSLogger.truncating)
        let entry = LabLogEntry(
            date: date,
            level: level,
            file: (file as NSString).lastPathComponent,
            function: function,
            line: line,
            message: processed.text,
            originalLength: message.count,
            truncated: processed.truncated
        )
        entries.append(entry)
        if entries.count > max(1, capacity) {
            entries.removeFirst(entries.count - max(1, capacity))
        }
        postChange()
        return true
    }

    func clear() {
        guard !entries.isEmpty else { return }
        entries.removeAll()
        postChange()
    }

    /// Snapshot/restore used by BASE-14 to leave the shared buffer untouched after testing.
    func snapshot() -> [LabLogEntry] {
        entries
    }

    func restore(_ snapshot: [LabLogEntry]) {
        entries = snapshot
        postChange()
    }

    /// Mirrors `JGSLogger` length limit and truncating rules exactly.
    static func truncatedMessage(_ message: String, lengthLimit: Int, truncating: JGSLogTruncating) -> (text: String, truncated: Bool) {
        let limit = lengthLimit > 0 ? max(lengthLimit, JGSLogger.lengthMin) : 0
        let original = message.count
        guard limit > 0, original > limit else {
            return (message, false)
        }
        switch truncating {
        case .middle:
            let head = String(message.prefix(limit / 2))
            let tail = String(message.suffix(limit / 2))
            return (head + "\n\n\t\t...\n\n\t\t" + tail + " (log count: \(original))", true)
        case .head:
            let tail = String(message.suffix(limit))
            return ("...\n\n\t\t" + tail + " (log count: \(original))", true)
        case .tail:
            let head = String(message.prefix(limit))
            return (head + "\n\n\t\t..." + " (log count: \(original))", true)
        @unknown default:
            return (message, false)
        }
    }

    private func postChange() {
        NotificationCenter.default.post(name: Self.didChangeNotification, object: self)
    }
}
