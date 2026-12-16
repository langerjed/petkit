// PetKit pet: a transparent window at the bottom of the screen with the pet in it.
// Shows pet.json's art (animated frames, one picture, or a drawn animal), breathes, blinks, wanders, can be dragged,
// says a line when clicked, opens the chat on double-click, and hops off the screen to quit.

import AppKit

// MARK: - The pet's view

final class PetView: NSView {
    let sprite: NSImage?
    let tint: NSColor
    var t: CGFloat = 0
    var hop: CGFloat = 0           // 0…1 height of the current hop
    var squash: CGFloat = 0        // a quick squish when poked or landing
    var blink: CGFloat = 0
    var facing: CGFloat = 1
    var thinking = false
    var walking: CGFloat = 0       // 0…1, eases in and out
    var walkPhase: CGFloat = 0
    var trickStart: CGFloat?       // set while a frame-animated trick plays
    var frames: [String: [NSImage]] = [:]
    let species: Species? = { let a = (petConfig.animal ?? "fox").lowercased(); return a == "blob" ? nil : Species.named(a) }()
    var fps: CGFloat { CGFloat(max(1, min(60, petConfig.frameRate ?? 10))) }
    var trickPlaying: Bool { guard let s = trickStart, let n = frames["trick"]?.count else { return false }; return t >= s && (t - s) * fps < CGFloat(n) }

    var onClick: (() -> Void)?
    var onDoubleClick: (() -> Void)?
    var onMenu: ((NSEvent) -> Void)?
    var onDrag: ((NSPoint) -> Void)?
    var onDragEnd: (() -> Void)?
    private var dragOffset: NSPoint?
    private(set) var dragging = false

    init(frame: NSRect, sprite: NSImage?, tint: NSColor) {
        self.sprite = sprite; self.tint = tint
        super.init(frame: frame)
    }
    required init?(coder: NSCoder) { fatalError() }

    override var isFlipped: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let size = petConfig.displaySize
        let base = NSPoint(x: bounds.midX, y: 10)
        let lift = hop * size * 0.35
        let breathe = sin(t * 2.2) * 0.02
        // Ground shadow shrinks while in the air.
        NSColor.black.withAlphaComponent(0.18 * (1 - hop * 0.6)).setFill()
        let sw = size * 0.7 * (1 - hop * 0.3)
        NSBezierPath(ovalIn: NSRect(x: base.x - sw / 2, y: base.y - 5, width: sw, height: 10)).fill()

        ctx.saveGState()
        ctx.translateBy(x: base.x, y: base.y + lift)
        ctx.scaleBy(x: facing * (1 + squash * 0.12), y: 1 - squash * 0.12 + breathe)
        if thinking { ctx.rotate(by: sin(t * 6) * 0.06) }
        if let image = currentFrame() ?? sprite {
            let aspect = image.size.width / max(1, image.size.height)
            let h = size, w = h * aspect
            image.draw(in: NSRect(x: -w / 2, y: 0, width: w, height: h))
        } else if let species {
            drawCritter(species, size: size, t: t, blink: blink, walk: walkPhase, walking: walking, colorOverride: petConfig.color, bellyOverride: petConfig.belly)
        } else {
            drawBlob(size)
        }
        ctx.restoreGState()
    }

    /// Picks the animation frame for the current state, if the pet has animated frames.
    func currentFrame() -> NSImage? {
        if let start = trickStart, let trick = frames["trick"], !trick.isEmpty {
            let i = Int((t - start) * fps)
            if i >= 0 && i < trick.count { return trick[i] }
        }
        if walking > 0.5, let walk = frames["walk"], !walk.isEmpty { return walk[Int(t * fps) % walk.count] }
        guard let idle = frames["idle"], !idle.isEmpty else { return nil }
        // The last idle frame is the blink; the frames before it loop slowly as breathing.
        if blink > 0.3 && idle.count > 1 { return idle[idle.count - 1] }
        let loop = max(1, idle.count - 1)
        return idle[loop == 1 ? 0 : Int(t * fps / 4) % loop]
    }

    /// The blob look (pet.json "animal": "blob"): a round, blinking blob in the pet's colour.
    func drawBlob(_ s: CGFloat) {
        let body = NSBezierPath(ovalIn: NSRect(x: -s * 0.45, y: 0, width: s * 0.9, height: s * 0.82))
        tint.blended(withFraction: 0.45, of: .black)!.setStroke(); body.lineWidth = max(1.5, s * 0.02)
        // Ears (pet.json "ears": cat, bunny, bear or none).
        let inner = tint.blended(withFraction: 0.35, of: .systemPink)!
        for side: CGFloat in [-1, 1] {
            switch petConfig.ears ?? "cat" {
            case "bunny":
                let ear = NSBezierPath(ovalIn: NSRect(x: side * s * 0.2 - s * 0.08, y: s * 0.6, width: s * 0.16, height: s * 0.42))
                tint.setFill(); ear.fill(); ear.stroke()
                inner.setFill(); NSBezierPath(ovalIn: NSRect(x: side * s * 0.2 - s * 0.04, y: s * 0.68, width: s * 0.08, height: s * 0.28)).fill()
            case "bear":
                let ear = NSBezierPath(ovalIn: NSRect(x: side * s * 0.3 - s * 0.11, y: s * 0.62, width: s * 0.22, height: s * 0.22))
                tint.setFill(); ear.fill(); ear.stroke()
                inner.setFill(); NSBezierPath(ovalIn: NSRect(x: side * s * 0.3 - s * 0.06, y: s * 0.67, width: s * 0.12, height: s * 0.12)).fill()
            case "antenna":
                if side > 0 {
                    let stalk = NSBezierPath(); stalk.move(to: NSPoint(x: 0, y: s * 0.8)); stalk.curve(to: NSPoint(x: s * 0.08, y: s * 1.02), controlPoint1: NSPoint(x: -s * 0.04, y: s * 0.9), controlPoint2: NSPoint(x: s * 0.06, y: s * 0.95))
                    let w = stalk.lineWidth; stalk.lineWidth = max(1.5, s * 0.025); stalk.stroke(); stalk.lineWidth = w
                    let glow = 0.75 + 0.25 * sin(t * 4)
                    NSColor.systemYellow.withAlphaComponent(glow).setFill()
                    let bulb = NSBezierPath(ovalIn: NSRect(x: s * 0.08 - s * 0.055, y: s * 1.02 - s * 0.055, width: s * 0.11, height: s * 0.11)); bulb.fill(); bulb.stroke()
                }
            case "none": break
            default:
                let ear = NSBezierPath()
                ear.move(to: NSPoint(x: side * s * 0.32, y: s * 0.62))
                ear.line(to: NSPoint(x: side * s * 0.36, y: s * 0.9))
                ear.line(to: NSPoint(x: side * s * 0.14, y: s * 0.76))
                ear.close(); tint.setFill(); ear.fill(); ear.stroke()
            }
        }
        // Body drawn again over the ear bases so they tuck in behind it.
        NSGradient(starting: tint.blended(withFraction: 0.25, of: .white)!, ending: tint.blended(withFraction: 0.2, of: .black)!)?.draw(in: body, angle: -90)
        body.stroke()
        // Eyes (they blink), cheeks and a little smile.
        let eyeH = s * 0.12 * (1 - blink * 0.9)
        NSColor(calibratedWhite: 0.1, alpha: 1).setFill()
        for side: CGFloat in [-1, 1] {
            NSBezierPath(ovalIn: NSRect(x: side * s * 0.15 - s * 0.045, y: s * 0.46 - eyeH / 2, width: s * 0.09, height: eyeH)).fill()
        }
        if blink < 0.5 {
            NSColor.white.setFill()
            for side: CGFloat in [-1, 1] { NSBezierPath(ovalIn: NSRect(x: side * s * 0.15 - s * 0.01, y: s * 0.48, width: s * 0.03, height: s * 0.03)).fill() }
        }
        NSColor.systemPink.withAlphaComponent(0.35).setFill()
        for side: CGFloat in [-1, 1] { NSBezierPath(ovalIn: NSRect(x: side * s * 0.25 - s * 0.05, y: s * 0.33, width: s * 0.1, height: s * 0.06)).fill() }
        let smile = NSBezierPath()
        smile.move(to: NSPoint(x: -s * 0.06, y: s * 0.36))
        smile.curve(to: NSPoint(x: s * 0.06, y: s * 0.36), controlPoint1: NSPoint(x: -s * 0.03, y: s * 0.31), controlPoint2: NSPoint(x: s * 0.03, y: s * 0.31))
        NSColor(calibratedWhite: 0.1, alpha: 1).setStroke(); smile.lineWidth = max(1.2, s * 0.018); smile.lineCapStyle = .round; smile.stroke()
    }

    override func mouseDown(with event: NSEvent) {
        if event.clickCount == 2 { onDoubleClick?(); return }
        dragOffset = event.locationInWindow; dragging = false
    }
    override func mouseDragged(with event: NSEvent) {
        guard let dragOffset, let window else { return }
        dragging = true
        let p = NSEvent.mouseLocation
        onDrag?(NSPoint(x: p.x - dragOffset.x, y: p.y - dragOffset.y))
        _ = window
    }
    override func mouseUp(with event: NSEvent) {
        if dragging { dragging = false; onDragEnd?() } else if event.clickCount == 1 { onClick?() }
        dragOffset = nil
    }
    override func rightMouseDown(with event: NSEvent) { onMenu?(event) }
}

// MARK: - Speech bubble

final class BubbleWindow: NSWindow {
    let label = NSTextField(wrappingLabelWithString: "")
    private var hideWork: DispatchWorkItem?

    init() {
        super.init(contentRect: NSRect(x: 0, y: 0, width: 220, height: 60), styleMask: [.borderless], backing: .buffered, defer: false)
        isOpaque = false; backgroundColor = .clear; hasShadow = true; level = .floating; ignoresMouseEvents = true
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        let box = NSView(); box.wantsLayer = true
        box.layer?.backgroundColor = NSColor.windowBackgroundColor.withAlphaComponent(0.97).cgColor
        box.layer?.cornerRadius = 12; box.layer?.borderWidth = 1; box.layer?.borderColor = NSColor.separatorColor.cgColor
        label.font = .systemFont(ofSize: 12.5); label.textColor = .labelColor; label.maximumNumberOfLines = 5
        box.addSubview(label); contentView = box
    }

    func say(_ text: String, above petFrame: NSRect, seconds: Double = 4) {
        label.stringValue = text
        let width: CGFloat = min(260, max(90, CGFloat(text.count) * 7 + 24))
        let fit = label.sizeThatFits(NSSize(width: width - 24, height: 400))
        let size = NSSize(width: width, height: min(110, fit.height + 18))
        label.frame = NSRect(x: 12, y: 9, width: width - 24, height: size.height - 18)
        setContentSize(size)
        follow(petFrame)
        orderFrontRegardless()
        hideWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.orderOut(nil) }
        hideWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }

    func follow(_ petFrame: NSRect) {
        let size = frame.size
        let vf = PetScreens.visibleFrame(for: petFrame)
        let y = petFrame.maxY + size.height <= vf.maxY ? petFrame.maxY - 6 : petFrame.minY - size.height + 6
        let preferred = NSPoint(x: petFrame.midX - size.width / 2, y: y)
        let origin = PetScreens.clamp(preferred, size: size, in: vf, inset: 6)
        if origin != frame.origin { setFrameOrigin(origin) }
    }
}

// MARK: - App

final class PetAppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    var view: PetView!
    var chat: PetChat!
    let bubble = BubbleWindow()
    var timer: Timer?
    var frameRate: Double = 0
    var paused = false
    var lastTick = CACurrentMediaTime()

    var x: CGFloat = 0               // window origin x; the pet always stands on the bottom of the screen
    var walkTarget: CGFloat?
    var hopPhase: CGFloat = -1       // ≥ 0 while hopping
    var nextWander: CGFloat = 20
    var nextBlink: CGFloat = 3
    var wanderOn = petConfig.wander ?? true
    var quitting = false

    var winSize: NSSize { let s = petConfig.displaySize; return NSSize(width: s * 1.5 + 40, height: s * 1.4 + 20) }
    /// The display the pet lives on: the menu-bar screen at first, then wherever it was last dropped.
    var screenID: CGDirectDisplayID?
    var screen: NSRect {
        (NSScreen.screens.first { $0.petDisplayID == screenID } ?? NSScreen.screens.first)?.visibleFrame ?? PetScreens.primaryVisibleFrame
    }
    var power: PetPowerWatch?
    lazy var loginItem = PetLoginMenuTarget(PetLoginItem(label: "local.petkit.\(petConfig.name.lowercased().filter { $0.isLetter || $0.isNumber })",
                                                         executable: Bundle.main.executablePath ?? CommandLine.arguments[0]))

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        var sprite: NSImage?
        if let file = petConfig.sprite, !file.isEmpty {
            sprite = Bundle.main.url(forResource: file, withExtension: nil).flatMap { NSImage(contentsOf: $0) }
        }
        x = clampX(screen.maxX - winSize.width - 40)
        window = NSWindow(contentRect: NSRect(origin: NSPoint(x: x, y: screen.minY), size: winSize), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false; window.backgroundColor = .clear; window.hasShadow = false
        window.level = .floating; window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        view = PetView(frame: NSRect(origin: .zero, size: winSize), sprite: sprite, tint: petConfig.tint)
        view.frames = petLoadFrames()
        view.onClick = { [weak self] in self?.poke() }
        view.onDoubleClick = { [weak self] in self?.chat.toggle() }
        view.onMenu = { [weak self] e in self?.showMenu(e) }
        view.onDrag = { [weak self] p in
            guard let self, !self.quitting else { return }
            self.walkTarget = nil
            self.moveWindow(to: p)
        }
        view.onDragEnd = { [weak self] in   // drop back down onto whichever screen it was dragged to
            guard let self, !self.quitting else { return }
            self.screenID = PetScreens.screen(for: self.window.frame)?.petDisplayID
            self.x = self.clampX(self.window.frame.minX); self.hopPhase = 0.5
        }
        window.contentView = view
        window.orderFrontRegardless()

        chat = PetChat(greeting: petConfig.greeting ?? "Hi! I'm \(petConfig.name). Ask me anything.")
        chat.anchorFrame = { [weak self] in self?.window.frame ?? .zero }
        chat.onBusy = { [weak self] busy in self?.view.thinking = busy }
        chat.onReply = { [weak self] text, _ in self?.say(text.count > 120 ? String(text.prefix(118)) + "…" : text, seconds: 6) }
        chat.onSay = { [weak self] text in self?.say(text) }

        power = PetPowerWatch { [weak self] asleep in self?.setPaused(asleep) }
        // A display was unplugged or rearranged: stay on a screen that still exists.
        PetScreens.onChange { [weak self] in
            guard let self else { return }
            if !NSScreen.screens.contains(where: { $0.petDisplayID == self.screenID }) { self.screenID = nil }
            self.x = self.clampX(self.x); if let t = self.walkTarget { self.walkTarget = self.clampX(t) }
            if !self.view.dragging { self.moveWindow(to: NSPoint(x: self.x, y: self.screen.minY)) }
            if self.bubble.isVisible { self.bubble.follow(self.window.frame) }
        }

        setFrameRate(60)
        hopPhase = 0
        say(petConfig.greeting.map { String($0.prefix(90)) } ?? "Hi! Double-click me to chat.")
    }

    // MARK: Frame rate: smooth while moving, light when calm, off while the screen sleeps or is locked.
    func setFrameRate(_ hz: Double) {
        guard hz != frameRate || timer == nil else { return }
        frameRate = hz
        timer?.invalidate()
        let t = Timer(timeInterval: 1 / hz, repeats: true) { [weak self] _ in self?.tick() }
        t.tolerance = 0.2 / hz
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }
    func setPaused(_ p: Bool) {
        guard p != paused else { return }
        paused = p
        if p { timer?.invalidate(); timer = nil; frameRate = 0 } else { lastTick = CACurrentMediaTime(); setFrameRate(60) }
    }

    func tick() {
        let now = CACurrentMediaTime()
        let dt = CGFloat(min(0.1, now - lastTick)); lastTick = now
        view.t += dt
        view.squash = max(0, view.squash - dt * 3)

        nextBlink -= dt
        if nextBlink <= 0 { view.blink = 1; nextBlink = CGFloat.random(in: 2.5...6) }
        view.blink = max(0, view.blink - dt * 7)

        if hopPhase >= 0 {
            hopPhase += dt / 0.55
            view.hop = sin(min(1, hopPhase) * .pi)
            if hopPhase >= 1 { hopPhase = -1; view.hop = 0; view.squash = 0.6 }
        }

        let movingWindow = quitting || !view.dragging
        let isWalking = walkTarget != nil && movingWindow
        view.walking = isWalking ? min(1, view.walking + dt * 6) : max(0, view.walking - dt * 6)
        view.walkPhase += dt * (quitting ? 16 : 9) * view.walking
        if let target = walkTarget, movingWindow {
            let speed: CGFloat = quitting ? 320 : 70
            let step = min(abs(target - x), speed * dt)
            view.facing = target > x ? 1 : -1
            x += view.facing * step
            // Pets with walk frames or drawn feet only bob a little; a single picture bounces along.
            let bounce: CGFloat = view.frames["walk"] != nil ? 0 : (view.sprite == nil && view.species != nil ? 0.07 : 0.25)
            view.hop = abs(sin(view.walkPhase)) * bounce
            if abs(target - x) < 0.5 {
                walkTarget = nil; view.hop = 0
                if quitting { NSApp.terminate(nil) }
            }
        }

        if wanderOn && !quitting && walkTarget == nil && hopPhase < 0 && !view.dragging && !chat.isVisible {
            nextWander -= dt
            if nextWander <= 0 {
                nextWander = CGFloat.random(in: 18...45)
                if Bool.random(), screen.width > winSize.width {
                    walkTarget = CGFloat.random(in: screen.minX...(screen.maxX - winSize.width))
                } else { hopPhase = 0 }
            }
        }

        if movingWindow { moveWindow(to: NSPoint(x: x, y: screen.minY)) }
        view.needsDisplay = true
        let lively = walkTarget != nil || view.walking > 0 || hopPhase >= 0 || view.dragging || view.squash > 0.01 || view.blink > 0.01 || view.thinking || view.trickPlaying || quitting
        setFrameRate(lively ? 60 : 12)
    }

    func moveWindow(to origin: NSPoint) {
        guard origin != window.frame.origin else { return }
        window.setFrameOrigin(origin)
        if bubble.isVisible { bubble.follow(window.frame) }
    }

    func clampX(_ value: CGFloat) -> CGFloat { quitting ? value : min(max(value, screen.minX), max(screen.minX, screen.maxX - winSize.width)) }

    // MARK: Interactions
    func say(_ text: String, seconds: Double = 4) { bubble.say(text, above: window.frame, seconds: seconds) }

    func poke() {
        if view.frames["trick"] != nil { view.trickStart = view.t } else { view.squash = 1; hopPhase = 0 }
        let lines = petConfig.idleLines ?? []
        say(lines.randomElement() ?? "Hi! Double-click me to chat.")
    }

    func showMenu(_ event: NSEvent) {
        let menu = NSMenu()
        chat.addMenuItems(to: menu)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Hop", action: #selector(hopNow), keyEquivalent: "").target = self
        if view.frames["trick"] != nil { menu.addItem(withTitle: "Do a Trick", action: #selector(trickNow), keyEquivalent: "").target = self }
        let wander = menu.addItem(withTitle: "Wander Around", action: #selector(toggleWander), keyEquivalent: ""); wander.target = self; wander.state = wanderOn ? .on : .off
        menu.addItem(loginItem.menuItem())
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit \(petConfig.name)", action: #selector(quit), keyEquivalent: "").target = self
        NSMenu.popUpContextMenu(menu, with: event, for: view)
    }

    @objc func hopNow() { hopPhase = 0 }
    @objc func trickNow() { view.trickStart = view.t }
    @objc func toggleWander() { wanderOn.toggle() }
    /// Waves goodbye and runs off the nearest edge of the screen, then quits.
    @objc func quit() {
        chat.hide(); quitting = true
        view.onDrag = nil
        window.ignoresMouseEvents = true
        say("Bye for now!", seconds: 1.5)
        let goRight = window.frame.midX > screen.midX
        walkTarget = goRight ? screen.maxX + 20 : screen.minX - winSize.width - 20
    }
}

/// Loads pet.json "frames" from the app bundle.
func petLoadFrames() -> [String: [NSImage]] {
    var out: [String: [NSImage]] = [:]
    for (state, files) in petConfig.frames ?? [:] {
        let images = files.compactMap { Bundle.main.url(forResource: $0, withExtension: nil).flatMap { NSImage(contentsOf: $0) } }
        if !images.isEmpty { out[state] = images }
    }
    return out
}

// <Pet> --snapshot <dir>: renders the pet to PNGs (poses, plus an animation strip) without opening a window.
// Used to make the README pictures; handy for checking a new sprite too.
if let i = CommandLine.arguments.firstIndex(of: "--snapshot"), i + 1 < CommandLine.arguments.count {
    let dir = URL(fileURLWithPath: CommandLine.arguments[i + 1])
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    _ = NSApplication.shared
    let s = petConfig.displaySize
    let size = NSSize(width: s * 1.5 + 40, height: s * 1.4 + 20)
    let sprite = petConfig.sprite.flatMap { $0.isEmpty ? nil : Bundle.main.url(forResource: $0, withExtension: nil) }.flatMap { NSImage(contentsOf: $0) }
    func render(_ name: String, _ setup: (PetView) -> Void) {
        let v = PetView(frame: NSRect(origin: .zero, size: size), sprite: sprite, tint: petConfig.tint)
        v.frames = petLoadFrames()
        setup(v)
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = size
        v.cacheDisplay(in: v.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent(name + ".png"))
    }
    render("idle") { $0.t = 0.7 }
    render("blink") { $0.blink = 1 }
    render("hop") { $0.hop = 0.85; $0.squash = 0 }
    render("squash") { $0.squash = 1 }
    render("walk") { $0.walking = 1; $0.walkPhase = 1.2; $0.t = 0.15 }
    render("trick") { $0.trickStart = 0; $0.t = 0.45 }
    // A 2.4 s loop at 20 fps: breathe, blink, hop, land.
    for f in 0..<48 {
        let t = CGFloat(f) / 20
        render(String(format: "frame-%02d", f)) { v in
            v.t = t
            v.blink = abs(t - 0.6) < 0.08 ? 1 : 0
            if v.frames["trick"] != nil {
                v.trickStart = 1.2          // frame pets play their trick
            } else {
                let hp = (t - 1.2) / 0.55
                v.hop = (0...1).contains(hp) ? sin(hp * .pi) : 0
                let land = t - 1.75
                v.squash = (0...0.35).contains(land) ? 0.6 * (1 - land / 0.35) : 0
            }
        }
    }
    exit(0)
}

// <Pet> --snapshot-animals <dir>: renders every drawn animal (idle, blink, walk) to compare looks.
if let i = CommandLine.arguments.firstIndex(of: "--snapshot-animals"), i + 1 < CommandLine.arguments.count {
    let dir = URL(fileURLWithPath: CommandLine.arguments[i + 1])
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    _ = NSApplication.shared
    let s: CGFloat = 220
    let size = NSSize(width: s * 1.3, height: s * 1.25)
    for name in ["fox", "cat", "bunny", "bear", "panda", "penguin", "frog", "mouse", "lion"] {
        for (pose, blink, walking, phase) in [("idle", CGFloat(0), CGFloat(0), CGFloat(0)), ("blink", 1, 0, 0), ("walk", 0, 1, 1.3)] {
            guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8,
                                             samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { continue }
            rep.size = size
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
            NSGraphicsContext.current?.cgContext.translateBy(x: size.width / 2, y: 14)
            drawCritter(Species.named(name), size: s, t: 0.6, blink: blink, walk: phase, walking: walking, colorOverride: nil, bellyOverride: nil)
            NSGraphicsContext.restoreGraphicsState()
            try? rep.representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent("\(name)-\(pose).png"))
        }
    }
    exit(0)
}

// <Pet> --snapshot-chat <file.png> "<question>" "<answer>": renders the chat window with one exchange (for docs).
if let i = CommandLine.arguments.firstIndex(of: "--snapshot-chat"), i + 3 < CommandLine.arguments.count {
    _ = NSApplication.shared
    let chat = PetChat(greeting: petConfig.greeting ?? "Hi!")
    chat.append("You", CommandLine.arguments[i + 2])
    chat.append(petConfig.name, CommandLine.arguments[i + 3])
    chat.window.setContentSize(NSSize(width: 420, height: 380))
    chat.transcript.scrollToBeginningOfDocument(nil)
    let v = chat.window.contentView!.superview ?? chat.window.contentView!
    if let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) {
        v.cacheDisplay(in: v.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: CommandLine.arguments[i + 1]))
    }
    exit(0)
}

petShellSingleInstance("/tmp/petkit-\(petConfig.name.lowercased().filter { $0.isLetter || $0.isNumber }).lock")   // already running → exit

let app = NSApplication.shared
let delegate = PetAppDelegate()
app.delegate = delegate
app.run()
