// PetKit's tests. tests/run-tests.sh compiles this file after engine/PetShell.swift, engine/PetKit.swift and
// engine/Critters.swift (not PetApp.swift, so no window opens) and runs it inside a temporary folder that holds a
// test pet.json, with PETKIT_SUPPORT_DIR pointing there too, so nothing is written outside that folder.

import AppKit

var failures = 0, passed = 0
func check(_ ok: Bool, _ what: String, file: String = #file, line: Int = #line) {
    if ok { passed += 1 } else { failures += 1; print("FAIL (line \(line)): \(what)") }
}
let fixture = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)

// MARK: Safety guard
func blocked(_ tool: String, _ input: [String: Any]) -> Bool { petGuardVerdict(tool: tool, input: input) != nil }
check(blocked("Read", ["file_path": "/Users/x/.ssh/id_ed25519"]), "blocks SSH keys")
check(blocked("Read", ["file_path": "/Users/x/app/.env"]), "blocks .env")
check(blocked("Read", ["file_path": "/Users/x/app/.env.local"]), "blocks .env.local")
check(!blocked("Read", ["file_path": "/Users/x/app/.env.example"]), "allows .env.example")
check(!blocked("Read", ["file_path": "/Users/x/app/README.md"]), "allows a README")
check(blocked("Read", ["file_path": "/Users/x/.aws/credentials"]), "blocks AWS credentials")
check(blocked("Read", ["file_path": "/Users/x/certs/server.pem"]), "blocks .pem files")
check(blocked("Read", ["file_path": "/Users/x/app/secrets/prod.yml"]), "blocks a secrets folder")
check(blocked("Read", ["file_path": "/Users/x/.config/gh/hosts.yml"]), "blocks the GitHub CLI token file")
check(blocked("Write", ["file_path": "/tmp/x"]), "blocks writing")
check(blocked("Edit", ["file_path": "/tmp/x"]), "blocks editing")
check(blocked("Bash", ["command": "ls"]), "blocks shell commands")
check(blocked("WebSearch", ["query": "news"]), "respects webSearch=false for search")
check(blocked("WebFetch", ["url": "https://example.com"]), "respects webSearch=false for fetch")
check(blocked("Read", [:]), "missing read path is denied")
check(blocked("Read", ["file_path": ".ssh/config"]), "relative credential paths are blocked")
let sampleSecret = fixture.appendingPathComponent(".env")
try Data().write(to: sampleSecret)
let link = fixture.appendingPathComponent("notes")
try FileManager.default.createSymbolicLink(at: link, withDestinationURL: sampleSecret)
check(blocked("Read", ["file_path": link.path]), "checks symlink targets")
check(blocked("Glob", ["pattern": "**/.env"]), "blocks globbing for .env")
check(!blocked("Glob", ["pattern": "**/*.swift"]), "allows ordinary globs")
check(blocked("Grep", ["pattern": "x", "path": "/Users/x/.ssh"]), "blocks grepping SSH")
check(!blocked("Grep", ["pattern": "password", "path": "/Users/x/app"]), "grep pattern text alone isn't blocked")

// MARK: Text helpers and shared memory (in the temporary support folder)
check(petKitDir.resolvingSymlinksInPath().path.hasPrefix(fixture.resolvingSymlinksInPath().path), "tests use a temporary support folder, not the real one: \(petKitDir.path)")
petRemember(pet: "Ember", you: "first\nline", reply: "ok")
petRemember(pet: "Mochi", you: String(repeating: "y", count: 900), reply: "sure")
let mem = petReadMemory()
check(mem.count == 2 && mem[0].you == "first line" && mem[1].you.count == 400, "remember stores flat, trimmed lines")
let perms = (try? FileManager.default.attributesOfItem(atPath: petMemoryFile.path)[.posixPermissions] as? Int) ?? 0
check(perms == 0o600, "memory file is private (600)")
check(petRecentMemory().contains("with Mochi"), "recent memory includes the newest entry")
for i in 0..<(petMemoryKeep + 60) { petRemember(pet: "Ember", you: "n\(i)", reply: "r") }
check(petReadMemory().count == petMemoryKeep && petReadMemory().last?.you == "n\(petMemoryKeep + 59)", "memory trims to the newest entries")
DispatchQueue.concurrentPerform(iterations: 12) { i in
    petRemember(pet: "Writer\(i)", you: "concurrent", reply: "ok")
}
check(Set(petReadMemory().suffix(12).map(\.pet)).count == 12, "concurrent writers preserve each exchange")
check((try? FileManager.default.attributesOfItem(atPath: petMemoryFile.path)[.posixPermissions] as? Int) == 0o600, "memory stays private after rotation")
check(petRecentMemory().count <= petMemoryPromptBudget + 200, "recent memory stays within the prompt budget")
check(petOneLine("a\nb", 10) == "a b", "petOneLine joins lines")
check(petOneLine(String(repeating: "x", count: 20), 10).count == 10, "petOneLine truncates to the limit")
check(petOneLine(String(repeating: "x", count: 20), 10).hasSuffix("…"), "petOneLine marks truncation")
let line = petMemoryLine(PetMemoryEntry(time: "2026-01-01 10:00", pet: "Ember", you: "hi", reply: "hello"))
check(line.contains("with Ember") && line.contains("Tester: hi") && line.hasSuffix("Ember: hello"), "memory line format: \(line)")
check(petExpand("~/x") == petHome.path + "/x", "petExpand expands ~")
check(petExpand("/abs") == "/abs", "petExpand leaves absolute paths")

// MARK: Config (the test pet.json in the fixture folder)
check(petConfig.name == "Tester", "reads pet.json from the current folder")
check(petConfig.ownerName == "Tester", "owner name")
check(petConfig.displaySize == 400, "size is capped at 400")
let c = petConfig.tint.usingColorSpace(.genericRGB)!
check(abs(c.redComponent - 1) < 0.01 && c.greenComponent < 0.01 && abs(c.blueComponent - 0) < 0.01, "#FF0000 tint parses")
var noOwner = PetConfig(name: "X", personality: "p"); noOwner.size = 10
check(noOwner.ownerName == "your human" && noOwner.displaySize == 48, "defaults: owner name and minimum size")
noOwner.color = "nonsense"
check(noOwner.tint.usingColorSpace(.deviceRGB) != nil, "a bad colour falls back instead of crashing")

// Every example pet's pet.json must decode, and its pictures must exist.
let kit = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "..")
let petDirs = ((try? FileManager.default.contentsOfDirectory(at: kit.appendingPathComponent("pets"), includingPropertiesForKeys: nil)) ?? []).filter { $0.hasDirectoryPath }
check(!petDirs.isEmpty, "found example pets in \(kit.path)/pets")
for dir in petDirs {
    guard let data = try? Data(contentsOf: dir.appendingPathComponent("pet.json")) else { check(false, "\(dir.lastPathComponent) has pet.json"); continue }
    do {
        let cfg = try JSONDecoder().decode(PetConfig.self, from: data)
        check(!cfg.name.isEmpty && !cfg.personality.isEmpty, "\(dir.lastPathComponent): name and personality set")
        let pictures = (cfg.sprite.map { [$0] } ?? []) + (cfg.frames ?? [:]).values.flatMap { $0 }
        for pic in pictures { check(FileManager.default.fileExists(atPath: dir.appendingPathComponent(pic).path), "\(dir.lastPathComponent): \(pic) exists") }
        if let a = cfg.animal { _ = Species.named(a) }
    } catch { check(false, "\(dir.lastPathComponent)/pet.json decodes: \(error)") }
}

// MARK: Projects (fixture: projects/alpha, projects/beta, projects/_private, projects/.hidden, extra)
let names = petLoadProjects().map(\.name)
check(names == ["alpha", "beta", "extra"], "projects skip _ and . folders, sorted, plus extras: \(names)")
let brain = PetBrain()
check(brain.tools == ["Read", "Grep", "Glob"], "webSearch false removes web tools: \(brain.tools)")
check(!brain.persona.contains("Search the web whenever"), "persona follows webSearch=false")
check(brain.persona.contains("alpha") && brain.persona.contains("(has README.md)"), "persona lists projects and marks READMEs")
check(brain.settingsFile.path.hasPrefix(petKitDir.path), "brain settings live in the PetKit support folder")
let hook = (try? String(contentsOf: brain.settingsFile, encoding: .utf8)) ?? ""
check(hook.contains("PreToolUse") && hook.contains("--guard"), "brain settings register the safety guard")
brain.sessionId = "abc"; check(PetBrain().sessionId == "abc", "the conversation survives a restart")
brain.reset(); check(PetBrain().sessionId == nil, "New Conversation forgets it")

// MARK: PetShell
let area = NSRect(x: 0, y: 0, width: 1000, height: 600)
check(PetScreens.clamp(NSPoint(x: -50, y: -50), size: NSSize(width: 100, height: 100), in: area) == NSPoint(x: 0, y: 0), "clamp pulls in from bottom-left")
check(PetScreens.clamp(NSPoint(x: 990, y: 590), size: NSSize(width: 100, height: 100), in: area, inset: 8) == NSPoint(x: 892, y: 492), "clamp pulls in from top-right with inset")
check(PetScreens.clamp(NSPoint(x: 5, y: 5), size: NSSize(width: 2000, height: 100), in: area) == NSPoint(x: 0, y: 5), "clamp copes with a window wider than the screen")
check(PetScreens.distance(area, NSPoint(x: 500, y: 300)) == 0, "distance inside is 0")
check(PetScreens.distance(area, NSPoint(x: 1003, y: 604)) == 5, "distance outside (3-4-5)")

let lockPath = fixture.appendingPathComponent("test.lock").path
check(petShellTakeLock(lockPath), "takes a free lock")
let otherFd = open(lockPath, O_RDWR)
check(flock(otherFd, LOCK_EX | LOCK_NB) != 0, "the lock is really held (a second open can't take it)")
close(otherFd)

var changes: [Bool] = []
let power = PetPowerWatch { changes.append($0) }
power.set("lock", true); power.set("screens", true); power.set("lock", false)
check(changes == [true] && power.asleep, "still asleep while the screens are off: \(changes)")
power.set("screens", false)
check(changes == [true, false] && !power.asleep, "wakes once everything is clear: \(changes)")
power.set("system", true); power.set("screens", false)
check(changes == [true, false, true, false], "screen wake also clears a system sleep: \(changes)")

// Use isolated notification centers. Never post sleep or lock events to the Mac.
let workspace = NotificationCenter(), distributed = NotificationCenter()
var transitions: [Bool] = []
var watch: PetPowerWatch? = PetPowerWatch(workspace: workspace, distributed: distributed) { transitions.append($0) }
for _ in 0..<2 { workspace.post(name: NSWorkspace.screensDidSleepNotification, object: nil) }
workspace.post(name: NSWorkspace.willSleepNotification, object: nil)
workspace.post(name: NSWorkspace.didWakeNotification, object: nil)
check(transitions == [true] && watch?.asleep == true, "dark wake leaves sleeping screens paused")
distributed.post(name: Notification.Name("com.apple.screenIsLocked"), object: nil)
workspace.post(name: NSWorkspace.screensDidWakeNotification, object: nil)
workspace.post(name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
distributed.post(name: Notification.Name("com.apple.screenIsUnlocked"), object: nil)
check(transitions == [true], "inactive session remains paused after unlock")
workspace.post(name: NSWorkspace.sessionDidBecomeActiveNotification, object: nil)
check(transitions == [true, false], "resumes exactly once when active")
watch = nil
workspace.post(name: NSWorkspace.willSleepNotification, object: nil)
check(transitions == [true, false], "released watch no longer fires")

let left = NSRect(x: -800, y: 0, width: 800, height: 600)
var monitors = [area, left]
var origin = NSPoint(x: -600, y: 120)
let displayObserver = PetScreens.onChange(center: workspace) {
    if let index = PetScreens.nearest(to: origin, in: monitors) {
        origin = PetScreens.clamp(origin, size: NSSize(width: 110, height: 110), in: monitors[index])
    }
}
workspace.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
check(origin.x == -600, "negative display coordinates survive unchanged")
monitors.removeLast()
workspace.post(name: NSApplication.didChangeScreenParametersNotification, object: nil)
check(origin == NSPoint(x: 0, y: 120), "display removal brings the pet back into view")
check(PetScreens.nearest(to: origin, in: []) == nil, "no displays during a switch")
workspace.removeObserver(displayObserver)

let agents = fixture.appendingPathComponent("LaunchAgents")
let login = PetLoginItem(label: "local.petkit.test", executable: "/Applications/Test.app/Contents/MacOS/Test", agentsDir: agents, useLaunchctl: false)
check(!login.isEnabled, "login item starts off")
check(login.setEnabled(true) && login.isEnabled, "login item turns on")
let written = NSDictionary(contentsOf: login.plistURL)
check(written?["Label"] as? String == "local.petkit.test", "plist has the label")
check((written?["ProgramArguments"] as? [String]) == ["/Applications/Test.app/Contents/MacOS/Test"], "plist runs the pet")
check((written?["KeepAlive"] as? [String: Bool])?["SuccessfulExit"] == false, "restarts only after a crash")
check(login.setEnabled(false) && !login.isEnabled, "login item turns off")
check(PetLoginItem.isDisabled("com.a", in: "\t\"com.a\" => disabled\n\t\"com.b\" => enabled"), "reads a disabled label")
check(!PetLoginItem.isDisabled("com.b", in: "\t\"com.a\" => disabled\n\t\"com.b\" => enabled"), "reads an enabled label")
check(PetLoginItem.isDisabled("com.a", in: "\t\"com.a\" => true"), "reads the older true/false format")

print("\(passed) passed, \(failures) failed")
exit(failures == 0 ? 0 : 1)
