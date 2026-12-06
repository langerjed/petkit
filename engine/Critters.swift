// Drawn animals for pets without their own art: pet.json "animal": fox, cat, bunny, bear, panda, penguin, frog, mouse or lion.
// A chibi sitting pose (big head, small body) drawn with vector paths, so it scales to any size and animates:
// breathing, blinking, walking feet, swaying tail. "color" and "belly" recolour any species.

import AppKit

struct Species {
    enum Ears { case pointy, tall, round, long, big, none }
    enum Tail { case bushy, thin, puff, stub, none }
    var main: String, belly: String, accent: String
    var ears: Ears, tail: Tail
    var beak = false, frogEyes = false, mane = false, pandaPatches = false, darkLimbs = false, whiskers = false, teeth = false

    static func named(_ name: String) -> Species {
        switch name.lowercased() {
        case "cat":     return Species(main: "#9AA3B5", belly: "#F4F1EE", accent: "#5D6577", ears: .pointy, tail: .thin, whiskers: true)
        case "bunny", "rabbit": return Species(main: "#EFE7E1", belly: "#FFFFFF", accent: "#F3A6B8", ears: .long, tail: .puff, teeth: true)
        case "bear":    return Species(main: "#9A6A43", belly: "#E8C9A0", accent: "#5B3A22", ears: .round, tail: .stub)
        case "panda":   return Species(main: "#F7F7F4", belly: "#FFFFFF", accent: "#2B2B2E", ears: .round, tail: .stub, pandaPatches: true, darkLimbs: true)
        case "penguin": return Species(main: "#2F3B52", belly: "#FFFFFF", accent: "#F59E2B", ears: .none, tail: .none, beak: true)
        case "frog":    return Species(main: "#72C352", belly: "#E3F6CF", accent: "#3F7F2B", ears: .none, tail: .none, frogEyes: true)
        case "mouse":   return Species(main: "#B8B3C4", belly: "#F3EFF6", accent: "#F2A3B5", ears: .big, tail: .thin, whiskers: true)
        case "lion":    return Species(main: "#F2B544", belly: "#FFE7B0", accent: "#B4621E", ears: .round, tail: .thin, mane: true)
        default:        return Species(main: "#EE7A3A", belly: "#FFF3E2", accent: "#3A2A26", ears: .tall, tail: .bushy, darkLimbs: true)   // fox
        }
    }
}

func petColor(_ hex: String?, _ fallback: String) -> NSColor {
    let h = (hex ?? fallback).trimmingCharacters(in: CharacterSet(charactersIn: "# "))
    guard h.count == 6, let v = UInt32(h, radix: 16) else { return petColor(fallback, "#888888") }
    return NSColor(calibratedRed: CGFloat((v >> 16) & 255) / 255, green: CGFloat((v >> 8) & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: 1)
}

/// Draws the animal with its feet at (0, 0), `s` points tall. `walk` is the walk-cycle phase (radians), `walking` 0…1.
func drawCritter(_ sp: Species, size s: CGFloat, t: CGFloat, blink: CGFloat, walk: CGFloat, walking: CGFloat, colorOverride: String?, bellyOverride: String?) {
    let main = petColor(colorOverride, sp.main)
    let belly = petColor(bellyOverride, sp.belly)
    let accent = petColor(nil, sp.accent)
    let ink = main.blended(withFraction: 0.55, of: NSColor(calibratedRed: 0.12, green: 0.08, blue: 0.07, alpha: 1))!
    let lw = max(1.4, s * 0.016)
    let limb = sp.darkLimbs ? accent : main.blended(withFraction: 0.08, of: .black)!

    func oval(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat, _ h: CGFloat) -> NSBezierPath {
        NSBezierPath(ovalIn: NSRect(x: (cx - w / 2) * s, y: (cy - h / 2) * s, width: w * s, height: h * s))
    }
    func paint(_ p: NSBezierPath, _ fill: NSColor, shade: Bool = true, stroke: Bool = true) {
        if shade, let g = NSGradient(starting: fill.blended(withFraction: 0.18, of: .white)!, ending: fill.blended(withFraction: 0.12, of: .black)!) {
            g.draw(in: p, angle: -90)
        } else { fill.setFill(); p.fill() }
        if stroke { ink.setStroke(); p.lineWidth = lw; p.stroke() }
    }
    func P(_ x: CGFloat, _ y: CGFloat) -> NSPoint { NSPoint(x: x * s, y: y * s) }

    let breathe = sin(t * 2.2) * 0.008
    let step = sin(walk) * walking            // -1…1 while walking
    let headBob = abs(sin(walk)) * walking * 0.015 + breathe

    // Tail (behind everything), on the +x side; it sways.
    let sway = sin(t * 2.6) * 0.05 + step * 0.06
    switch sp.tail {
    case .bushy:
        let tail = NSBezierPath()
        tail.move(to: P(0.16, 0.12))
        tail.curve(to: P(0.44 + sway, 0.5), controlPoint1: P(0.42, 0.02), controlPoint2: P(0.56 + sway, 0.3))
        tail.curve(to: P(0.24, 0.28), controlPoint1: P(0.36 + sway, 0.56), controlPoint2: P(0.3, 0.4))
        tail.close()
        paint(tail, main)
        let tip = NSBezierPath()
        tip.move(to: P(0.40 + sway * 0.9, 0.36))
        tip.curve(to: P(0.44 + sway, 0.5), controlPoint1: P(0.47 + sway, 0.38), controlPoint2: P(0.49 + sway, 0.44))
        tip.curve(to: P(0.33 + sway * 0.8, 0.42), controlPoint1: P(0.4 + sway, 0.52), controlPoint2: P(0.35, 0.48))
        tip.close()
        paint(tip, belly, shade: false)
    case .thin:
        let tail = NSBezierPath()
        tail.move(to: P(0.17, 0.1))
        tail.curve(to: P(0.36 + sway, 0.38), controlPoint1: P(0.4, 0.04), controlPoint2: P(0.44 + sway, 0.22))
        ink.setStroke(); tail.lineWidth = s * 0.05; tail.lineCapStyle = .round; tail.stroke()
        main.setStroke(); tail.lineWidth = s * 0.05 - lw * 2; tail.stroke()
        if sp.mane { paint(oval(0.37 + sway, 0.4, 0.09, 0.09), accent) }
    case .puff: paint(oval(0.24, 0.12, 0.13, 0.12), belly)
    case .stub: paint(oval(0.22, 0.1, 0.09, 0.08), sp.darkLimbs ? accent : main)
    case .none: break
    }

    // Back feet (alternate lifting while walking).
    for side: CGFloat in [-1, 1] {
        let lift = max(0, step * side) * 0.05
        let foot = sp.beak ? accent : limb
        paint(oval(side * 0.15, 0.04 + lift, 0.19, 0.09), foot)
    }

    // Body.
    let body = oval(0, 0.24 + breathe, 0.5, 0.42)
    paint(body, sp.pandaPatches ? main : main)
    if sp.pandaPatches {   // dark shoulder band
        NSGraphicsContext.saveGraphicsState(); body.addClip()
        accent.setFill(); oval(0, 0.36, 0.62, 0.17).fill()
        NSGraphicsContext.restoreGraphicsState()
        ink.setStroke(); body.lineWidth = lw; body.stroke()
    }
    paint(oval(0, 0.2 + breathe, 0.3, 0.27), belly, shade: false, stroke: false)

    // Front paws, or flippers.
    for side: CGFloat in [-1, 1] {
        if sp.beak {
            let flip = NSBezierPath()
            flip.move(to: P(side * 0.2, 0.36))
            flip.curve(to: P(side * (0.3 + abs(step) * 0.03), 0.14), controlPoint1: P(side * 0.32, 0.32), controlPoint2: P(side * 0.34, 0.2))
            flip.curve(to: P(side * 0.2, 0.36), controlPoint1: P(side * 0.24, 0.14), controlPoint2: P(side * 0.19, 0.26))
            paint(flip, main)
        } else {
            let lift = max(0, -step * side) * 0.04
            paint(oval(side * 0.1, 0.07 + lift, 0.13, 0.1), limb)
        }
    }

    // Head.
    let hy = 0.62 + headBob
    // Lion's mane: a scalloped ring behind the head.
    if sp.mane {
        let mane = NSBezierPath()
        let n = 18
        for i in 0...n {
            let a = CGFloat(i) / CGFloat(n) * 2 * .pi
            let r: CGFloat = 0.36 + (i % 2 == 0 ? 0.02 : -0.005) + sin(t * 2 + CGFloat(i)) * 0.004
            let p = P(cos(a) * r, hy - 0.01 + sin(a) * r * 0.88)
            if i == 0 { mane.move(to: p) } else {
                let mid = (CGFloat(i) - 0.5) / CGFloat(n) * 2 * .pi
                mane.curve(to: p, controlPoint1: P(cos(mid) * (r + 0.045), hy - 0.01 + sin(mid) * (r + 0.045) * 0.9), controlPoint2: P(cos(mid) * (r + 0.045), hy - 0.01 + sin(mid) * (r + 0.045) * 0.88))
            }
        }
        mane.close(); paint(mane, accent)
    }
    // Ears (behind the head).
    for side: CGFloat in [-1, 1] {
        let twitch = side * sin(t * 1.3 + side) * 0.008
        switch sp.ears {
        case .pointy, .tall:
            let tall: CGFloat = sp.ears == .tall ? 0.36 : 0.28
            let ear = NSBezierPath()
            ear.move(to: P(side * 0.31, hy + 0.08))
            ear.curve(to: P(side * (0.26 + twitch), hy + tall), controlPoint1: P(side * 0.33, hy + 0.2), controlPoint2: P(side * 0.29, hy + tall - 0.04))
            ear.curve(to: P(side * 0.09, hy + 0.2), controlPoint1: P(side * 0.2, hy + tall - 0.04), controlPoint2: P(side * 0.13, hy + 0.25))
            ear.close()
            paint(ear, main)
            let inner = NSBezierPath()
            inner.move(to: P(side * 0.27, hy + 0.12))
            inner.line(to: P(side * (0.25 + twitch), hy + tall - 0.07))
            inner.line(to: P(side * 0.15, hy + 0.2))
            inner.close()
            (sp.ears == .tall ? accent : belly.blended(withFraction: 0.3, of: .systemPink)!).setFill(); inner.fill()
        case .round:
            let ear = oval(side * 0.24, hy + 0.23, 0.17, 0.16)
            paint(ear, sp.pandaPatches ? accent : main)
            if !sp.pandaPatches { (sp.mane ? accent : belly).withAlphaComponent(0.9).setFill(); oval(side * 0.24, hy + 0.225, 0.09, 0.085).fill() }
        case .big:
            paint(oval(side * 0.27, hy + 0.2, 0.26, 0.26), main)
            accent.withAlphaComponent(0.8).setFill(); oval(side * 0.27, hy + 0.2, 0.17, 0.17).fill()
        case .long:
            let lean = side * (0.03 + sin(t * 1.1 + side) * 0.01)
            let ear = NSBezierPath()
            ear.move(to: P(side * 0.07, hy + 0.17))
            ear.curve(to: P(side * 0.11 + lean, hy + 0.52), controlPoint1: P(side * 0.02, hy + 0.34), controlPoint2: P(side * 0.04 + lean, hy + 0.52))
            ear.curve(to: P(side * 0.21, hy + 0.17), controlPoint1: P(side * 0.2 + lean, hy + 0.52), controlPoint2: P(side * 0.24, hy + 0.34))
            ear.close()
            paint(ear, main)
            let inner = NSBezierPath()
            inner.move(to: P(side * 0.105, hy + 0.2))
            inner.curve(to: P(side * 0.12 + lean, hy + 0.46), controlPoint1: P(side * 0.08, hy + 0.34), controlPoint2: P(side * 0.09 + lean, hy + 0.46))
            inner.curve(to: P(side * 0.175, hy + 0.2), controlPoint1: P(side * 0.16 + lean, hy + 0.46), controlPoint2: P(side * 0.19, hy + 0.34))
            inner.close(); accent.withAlphaComponent(0.85).setFill(); inner.fill()
        case .none: break
        }
    }
    let head = oval(0, hy, 0.66, 0.56)
    paint(head, main)
    if sp.beak {   // penguin's white face
        let face = NSBezierPath()
        face.move(to: P(0, hy + 0.12))
        face.curve(to: P(0, hy - 0.25), controlPoint1: P(-0.36, hy + 0.3), controlPoint2: P(-0.34, hy - 0.2))
        face.curve(to: P(0, hy + 0.12), controlPoint1: P(0.34, hy - 0.2), controlPoint2: P(0.36, hy + 0.3))
        NSGraphicsContext.saveGraphicsState(); head.addClip(); belly.setFill(); face.fill(); NSGraphicsContext.restoreGraphicsState()
    }
    if sp.pandaPatches {
        accent.setFill()
        for side: CGFloat in [-1, 1] {
            let patch = oval(side * 0.135, hy - 0.005, 0.15, 0.19)
            var tf = AffineTransform(); tf.translate(x: side * 0.135 * s, y: (hy - 0.005) * s); tf.rotate(byDegrees: side * -28); tf.translate(x: -side * 0.135 * s, y: -(hy - 0.005) * s)
            patch.transform(using: tf); patch.fill()
        }
    }
    if sp.frogEyes {   // eye bumps on top of the head
        for side: CGFloat in [-1, 1] { paint(oval(side * 0.15, hy + 0.2, 0.22, 0.2), main) }
    }

    // Muzzle.
    if !sp.beak && !sp.frogEyes {
        paint(oval(0, hy - 0.115, 0.27, 0.17), belly, shade: false, stroke: false)
    }

    // Eyes: big, shiny, blinking.
    let eyeY = sp.frogEyes ? hy + 0.2 : hy + 0.02
    let eyeX: CGFloat = sp.frogEyes ? 0.15 : 0.135
    let eyeH = (sp.frogEyes ? 0.11 : 0.125) * (1 - blink * 0.9)
    for side: CGFloat in [-1, 1] {
        if sp.frogEyes { NSColor.white.setFill(); oval(side * eyeX, eyeY, 0.15, 0.14).fill() }
        let pupil = NSColor(calibratedRed: 0.13, green: 0.09, blue: 0.08, alpha: 1)
        if blink > 0.6 {
            let lid = NSBezierPath()
            lid.move(to: P(side * eyeX - 0.045, eyeY + 0.005)); lid.curve(to: P(side * eyeX + 0.045, eyeY + 0.005), controlPoint1: P(side * eyeX - 0.02, eyeY - 0.025), controlPoint2: P(side * eyeX + 0.02, eyeY - 0.025))
            pupil.setStroke(); lid.lineWidth = lw * 1.2; lid.lineCapStyle = .round; lid.stroke()
        } else {
            pupil.setFill(); oval(side * eyeX, eyeY, 0.095, eyeH).fill()
            NSColor.white.setFill()
            oval(side * eyeX - 0.018, eyeY + eyeH * 0.22, 0.036, 0.036 * (eyeH / 0.125)).fill()
            NSColor.white.withAlphaComponent(0.8).setFill()
            oval(side * eyeX + 0.02, eyeY - eyeH * 0.25, 0.016, 0.016).fill()
        }
    }
    // Blush.
    NSColor.systemPink.withAlphaComponent(0.28).setFill()
    for side: CGFloat in [-1, 1] { oval(side * 0.225, hy - 0.08, 0.1, 0.055).fill() }

    // Nose and mouth, or beak, or a frog smile.
    let dark = NSColor(calibratedRed: 0.16, green: 0.1, blue: 0.09, alpha: 1)
    if sp.beak {
        let beak = NSBezierPath()
        beak.move(to: P(-0.055, hy - 0.06)); beak.line(to: P(0.055, hy - 0.06)); beak.line(to: P(0, hy - 0.13)); beak.close()
        accent.setFill(); beak.fill(); ink.setStroke(); beak.lineWidth = lw * 0.8; beak.stroke()
    } else if sp.frogEyes {
        let smile = NSBezierPath()
        smile.move(to: P(-0.16, hy - 0.02)); smile.curve(to: P(0.16, hy - 0.02), controlPoint1: P(-0.08, hy - 0.13), controlPoint2: P(0.08, hy - 0.13))
        dark.setStroke(); smile.lineWidth = lw * 1.1; smile.lineCapStyle = .round; smile.stroke()
    } else {
        let nose = NSBezierPath()
        nose.move(to: P(-0.04, hy - 0.06)); nose.curve(to: P(0.04, hy - 0.06), controlPoint1: P(-0.02, hy - 0.045), controlPoint2: P(0.02, hy - 0.045))
        nose.curve(to: P(0, hy - 0.1), controlPoint1: P(0.035, hy - 0.08), controlPoint2: P(0.01, hy - 0.1))
        nose.curve(to: P(-0.04, hy - 0.06), controlPoint1: P(-0.01, hy - 0.1), controlPoint2: P(-0.035, hy - 0.08))
        (sp.ears == .big || sp.ears == .long ? accent.blended(withFraction: 0.3, of: .black)! : dark).setFill(); nose.fill()
        let mouth = NSBezierPath()
        mouth.move(to: P(-0.055, hy - 0.135)); mouth.curve(to: P(0, hy - 0.115), controlPoint1: P(-0.04, hy - 0.155), controlPoint2: P(-0.01, hy - 0.15))
        mouth.curve(to: P(0.055, hy - 0.135), controlPoint1: P(0.01, hy - 0.15), controlPoint2: P(0.04, hy - 0.155))
        mouth.move(to: P(0, hy - 0.1)); mouth.line(to: P(0, hy - 0.118))
        dark.setStroke(); mouth.lineWidth = lw * 0.9; mouth.lineCapStyle = .round; mouth.stroke()
        if sp.teeth {
            NSColor.white.setFill(); let tooth = NSBezierPath(roundedRect: NSRect(x: -0.02 * s, y: (hy - 0.175) * s, width: 0.04 * s, height: 0.045 * s), xRadius: 0.008 * s, yRadius: 0.008 * s)
            tooth.fill(); dark.setStroke(); tooth.lineWidth = lw * 0.6; tooth.stroke()
        }
    }
    if sp.whiskers {
        dark.withAlphaComponent(0.55).setStroke()
        for side: CGFloat in [-1, 1] {
            for k: CGFloat in [-1, 1] {
                let w = NSBezierPath(); w.move(to: P(side * 0.1, hy - 0.1 + k * 0.012)); w.line(to: P(side * 0.27, hy - 0.08 + k * 0.035))
                w.lineWidth = lw * 0.6; w.stroke()
            }
        }
    }
}
