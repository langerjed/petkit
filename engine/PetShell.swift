// PetShell: the app plumbing every desktop pet needs, whatever it looks like.
//   - one copy running at a time (a lock file)
//   - pausing while the screen sleeps or is locked, or another user is active
//   - finding the right screen on a Mac with several displays, and noticing when displays change
//   - an optional "Start at Login" switch (a LaunchAgent in ~/Library/LaunchAgents)
// Nothing here knows about a particular pet. PetKit pets and Jed's own pets (Sol, Rocky, Roondolo) all compile this file.

import AppKit
import Darwin

// MARK: - Single instance

private var petShellLockFds: [String: Int32] = [:]

/// Takes the lock at `path`. Returns false if another copy already holds it. The lock is held until the process exits.
@discardableResult func petShellTakeLock(_ path: String) -> Bool {
    if petShellLockFds[path] != nil { return true }
    let fd = open(path, O_CREAT | O_RDWR, 0o600)
    guard fd >= 0 else { return false }
    if flock(fd, LOCK_EX | LOCK_NB) != 0 { close(fd); return false }
    petShellLockFds[path] = fd
    return true
}

/// Exits quietly (status 0) if another copy of this pet is already running.
func petShellSingleInstance(_ path: String) {
    if !petShellTakeLock(path) { exit(0) }
}

// MARK: - Sleep, wake and lock

/// Calls `onChange(true)` when the pet should stop animating (screens asleep, screen locked, or the user switched away)
/// and `onChange(false)` when it may start again. Repeated notifications of the same state are collapsed.
final class PetPowerWatch {
    private(set) var asleep = false
    private var reasons = Set<String>()
    private var tokens: [(NotificationCenter, NSObjectProtocol)] = []
    private let onChange: (Bool) -> Void

    init(workspace wc: NotificationCenter = NSWorkspace.shared.notificationCenter,
         distributed dc: NotificationCenter = DistributedNotificationCenter.default(),
         onChange: @escaping (Bool) -> Void) {
        self.onChange = onChange
        let pairs: [(NotificationCenter, Notification.Name, String, Bool)] = [
            (wc, NSWorkspace.screensDidSleepNotification, "screens", true),
            (wc, NSWorkspace.screensDidWakeNotification, "screens", false),
            (wc, NSWorkspace.willSleepNotification, "system", true),
            (wc, NSWorkspace.didWakeNotification, "system", false),
            (wc, NSWorkspace.sessionDidResignActiveNotification, "session", true),
            (wc, NSWorkspace.sessionDidBecomeActiveNotification, "session", false),
            (dc, Notification.Name("com.apple.screenIsLocked"), "lock", true),
            (dc, Notification.Name("com.apple.screenIsUnlocked"), "lock", false),
        ]
        for (center, name, reason, on) in pairs {
            tokens.append((center, center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.set(reason, on) }))
        }
    }
    deinit { for (c, t) in tokens { c.removeObserver(t) } }

    /// Public so tests (and pets) can drive it directly.
    func set(_ reason: String, _ on: Bool) {
        if on { reasons.insert(reason) } else { reasons.remove(reason) }
        // A dark wake can leave the display asleep. Only a display wake implies both are up.
        if !on && reason == "screens" { reasons.remove("system") }
        let now = !reasons.isEmpty
        guard now != asleep else { return }
        asleep = now
        onChange(now)
    }
}

// MARK: - Screens

extension NSScreen {
    var petDisplayID: CGDirectDisplayID? { (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value }
}

enum PetScreens {
    // Work with rectangles so hot-plug behavior can be tested without a second monitor.
    static func nearest(to point: NSPoint, in frames: [NSRect]) -> Int? {
        frames.firstIndex { $0.contains(point) }
            ?? frames.indices.min { distance(frames[$0], point) < distance(frames[$1], point) }
    }

    /// The screen that holds `point`, or the nearest one when the point falls in a gap.
    static func screen(containing point: NSPoint) -> NSScreen? {
        let screens = NSScreen.screens
        return nearest(to: point, in: screens.map(\.frame)).map { screens[$0] }
    }
    static func screen(for rect: NSRect) -> NSScreen? { screen(containing: NSPoint(x: rect.midX, y: rect.midY)) }

    /// Visible area (without menu bar and Dock) of the screen under `rect`.
    static func visibleFrame(for rect: NSRect) -> NSRect {
        screen(for: rect)?.visibleFrame ?? NSScreen.screens.first?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1400, height: 900)
    }
    /// The menu-bar screen (stays put, unlike NSScreen.main, which follows the focused window).
    static var primaryVisibleFrame: NSRect { NSScreen.screens.first?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1400, height: 900) }

    /// Moves `origin` so a window of `size` fits inside `area`, `inset` points from the edges.
    static func clamp(_ origin: NSPoint, size: NSSize, in area: NSRect, inset: CGFloat = 0) -> NSPoint {
        let maxX = max(area.minX + inset, area.maxX - size.width - inset)
        let maxY = max(area.minY + inset, area.maxY - size.height - inset)
        return NSPoint(x: min(max(origin.x, area.minX + inset), maxX), y: min(max(origin.y, area.minY + inset), maxY))
    }

    static func distance(_ r: NSRect, _ p: NSPoint) -> CGFloat {
        let dx = max(r.minX - p.x, 0, p.x - r.maxX), dy = max(r.minY - p.y, 0, p.y - r.maxY)
        return (dx * dx + dy * dy).squareRoot()
    }

    /// Calls `handler` (on the main queue) when displays are added, removed, moved or resized.
    @discardableResult static func onChange(center: NotificationCenter = .default, _ handler: @escaping () -> Void) -> NSObjectProtocol {
        center.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { _ in handler() }
    }
}

// MARK: - Files shared between pet processes

/// Serialize writers on a separate inode. Readers see either complete version of the log.
func petStoreMemoryLine(_ line: Data, in file: URL, keeping limit: Int) throws {
    let dir = file.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let lock = open(file.path + ".lock", O_CREAT | O_RDWR | O_CLOEXEC | O_NOFOLLOW, 0o600)
    guard lock >= 0 else { throw POSIXError(.EACCES) }
    defer { close(lock) }
    guard flock(lock, LOCK_EX) == 0 else { throw POSIXError(.EIO) }
    let prior: Data
    do { prior = try Data(contentsOf: file) }
    catch CocoaError.fileReadNoSuchFile { prior = Data() }
    var data = Data()
    for row in prior.split(separator: 10).suffix(max(0, limit - 1)) {
        data.append(row)
        data.append(10)
    }
    data.append(line)
    data.append(10)
    let temp = dir.appendingPathComponent(".memory-" + UUID().uuidString)
    let fd = open(temp.path, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC, 0o600)
    guard fd >= 0 else { throw POSIXError(.EACCES) }
    defer { unlink(temp.path) }
    let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
    try handle.write(contentsOf: data)
    try handle.close()
    guard rename(temp.path, file.path) == 0 else { throw POSIXError(.EIO) }
}

/// Claude runs the hook through a shell. Keep every character of the app path literal.
func petGuardCommand(_ executable: String) -> String {
    "'" + executable.replacingOccurrences(of: "'", with: "'\\''") + "' --guard"
}

// MARK: - Start at login (a per-user LaunchAgent)

/// Writes or removes ~/Library/LaunchAgents/<label>.plist. The agent starts the pet at login and restarts it
/// if it crashes (a normal Quit exits with status 0, so it stays quit). Turning it on doesn't start a second copy now.
struct PetLoginItem {
    let label: String
    let executable: String
    var agentsDir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents")
    var useLaunchctl = true

    var plistURL: URL { agentsDir.appendingPathComponent("\(label).plist") }

    var plist: [String: Any] {
        ["Label": label, "ProgramArguments": [executable], "RunAtLoad": true,
         "KeepAlive": ["SuccessfulExit": false], "ProcessType": "Interactive"]
    }

    var isEnabled: Bool {
        guard FileManager.default.fileExists(atPath: plistURL.path) else { return false }
        guard useLaunchctl else { return true }
        // `launchctl disable` (used by Rocky's installer for Sol) keeps the file but stops it starting.
        let out = PetLoginItem.launchctl(["print-disabled", "gui/\(getuid())"])
        return !PetLoginItem.isDisabled(label, in: out)
    }

    static func isDisabled(_ label: String, in printDisabled: String) -> Bool {
        printDisabled.split(separator: "\n").contains { line in
            line.contains("\"\(label)\"") && (line.contains("=> disabled") || line.contains("=> true"))
        }
    }

    @discardableResult func setEnabled(_ on: Bool) -> Bool {
        let fm = FileManager.default
        if on {
            do {
                try fm.createDirectory(at: agentsDir, withIntermediateDirectories: true)
                let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
                try data.write(to: plistURL, options: .atomic)
            } catch { return false }
            if useLaunchctl { PetLoginItem.launchctl(["enable", "gui/\(getuid())/\(label)"]) }
            return true
        }
        if fm.fileExists(atPath: plistURL.path) { try? fm.removeItem(at: plistURL) }
        return !fm.fileExists(atPath: plistURL.path)
    }

    @discardableResult static func launchctl(_ args: [String]) -> String {
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/bin/launchctl"); p.arguments = args
        let pipe = Pipe(); p.standardOutput = pipe; p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return "" }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        return String(data: data, encoding: .utf8) ?? ""
    }
}

/// A menu item that shows and flips a login item. Keep a reference to the target while the menu is open.
final class PetLoginMenuTarget: NSObject {
    let item: PetLoginItem
    var onChange: ((Bool) -> Void)?
    init(_ item: PetLoginItem) { self.item = item }
    func menuItem() -> NSMenuItem {
        let m = NSMenuItem(title: "Start at Login", action: #selector(toggle), keyEquivalent: "")
        m.target = self; m.state = item.isEnabled ? .on : .off
        return m
    }
    @objc func toggle() {
        let on = !item.isEnabled
        if item.setEnabled(on) { onChange?(on) }
    }
}
