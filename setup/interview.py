#!/usr/bin/env python3
"""PetKit setup interview: Claude asks you a few questions and designs your pet.

Run by new-pet.command. Writes the new pet folder's path to the file named by $PETKIT_RESULT and exits 0,
or exits 2 when Claude isn't available (new-pet.command then falls back to plain questions).
Claude gets no tools here: it only talks. This script writes pet.json itself.
"""
import glob, json, os, re, shutil, subprocess, sys, tempfile
from build import executable_name

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ANIMALS = ["fox", "cat", "bunny", "bear", "panda", "penguin", "frog", "mouse", "lion"]

SYSTEM = """You are PetKit's friendly setup guide. PetKit makes a small desktop pet for macOS: it lives at the bottom of \
the screen (breathes, blinks, hops, wanders, can be dragged), and double-clicking it opens a chat where it answers \
in its own personality, powered by Claude.

What a pet CAN do (only offer these): chat in character; read the user's project folders (README.md / PROJECT_CONTEXT.md \
and code) to explain or summarise projects; search the web for current info (news, scores, docs, prices); remember past \
chats, shared with the user's other PetKit pets. It CANNOT edit files, run commands, send messages, set reminders or \
notifications, or see the screen. If the user asks for something it can't do, say so kindly and suggest the closest thing it can.

How it can look: a cute drawn cartoon animal, one of fox, cat, bunny, bear, panda, penguin, frog, mouse or lion, optionally \
recoloured with a body colour and a belly colour (#RRGGBB), and a size in points (70-200, default 110); OR the user's own PNG \
picture (a transparent background works best).

Interview the user to design their pet. Rules:
- Ask ONE short question at a time (one or two sentences), warm and a little playful. Offer 2-4 quick example answers.
- Cover, in roughly this order: what they want the pet for (its skills/focus); its name; its personality and how it talks; \
its look (which animal, optional colours, size, or their own PNG; suggest something fitting); which project folders it may read, if any \
(paths like ~/Code; "none" is fine); whether it may search the web; whether it should remember chats; whether it should \
wander around; what to call the user.
- Combine or skip questions when an answer already covers them. Aim to finish in about 6-9 questions.
- Then show a short summary and ask if they'd like to change anything.
- When they're happy, reply with one friendly sentence and then ONLY this, filled in:
<pet>{"name": "...", "owner": "...", "personality": "2-4 vivid sentences describing the pet in the third person, including how it talks", \
"greeting": "first chat line, in character", "skills": ["3-5 short focus areas"], "projectsFolders": ["~/..."], \
"animal": "fox|cat|bunny|bear|panda|penguin|frog|mouse|lion", "color": "#RRGGBB or empty for the animal's own colours", \
"belly": "#RRGGBB or empty", "size": 110, "sprite": "/absolute/or/~/path.png or empty", \
"idleLines": ["4-6 short in-character lines said when clicked"], "webSearch": true, "shareMemory": true, "wander": true}</pet>
Never output the <pet> block before the user has confirmed the summary. Plain text only, no markdown headings."""


def find_claude():
    home = os.path.expanduser("~")
    for p in [f"{home}/.local/bin/claude", f"{home}/.claude/local/claude", "/opt/homebrew/bin/claude", "/usr/local/bin/claude"]:
        if os.access(p, os.X_OK):
            return p
    found = shutil.which("claude")
    if found:
        return found
    bundled = sorted(glob.glob(f"{home}/Library/Application Support/Claude/claude-code/*/*/claude.app/Contents/MacOS/claude"))
    return bundled[-1] if bundled else None


def claude_env():
    env = dict(os.environ)
    # Same token the pets use, if connect-claude.command saved one.
    service = os.environ.get("PETKIT_KEYCHAIN_SERVICE", "PetKit - Claude token")
    r = subprocess.run(["/usr/bin/security", "find-generic-password", "-s", service, "-w"], capture_output=True, text=True)
    if r.returncode == 0 and r.stdout.strip():
        env["CLAUDE_CODE_OAUTH_TOKEN"] = r.stdout.strip()
    return env


class Guide:
    def __init__(self, claude):
        self.claude, self.session, self.env = claude, None, claude_env()
        self.cwd = tempfile.mkdtemp(prefix="petkit-setup-")

    def say(self, text):
        args = [self.claude, "-p", text, "--output-format", "json", "--system-prompt", SYSTEM, "--tools", "",
                "--setting-sources", "local", "--strict-mcp-config", "--model", "sonnet"]
        if self.session:
            args += ["--resume", self.session]
        r = subprocess.run(args, capture_output=True, text=True, env=self.env, cwd=self.cwd, timeout=180, stdin=subprocess.DEVNULL)
        try:
            out = json.loads(r.stdout)
        except json.JSONDecodeError:
            raise RuntimeError((r.stderr or r.stdout or "no output").strip()[:300])
        if out.get("is_error"):
            raise RuntimeError(str(out.get("result", "error"))[:300])
        self.session = out.get("session_id", self.session)
        return out.get("result", "").strip()


def clean(cfg):
    name = re.sub(r'["/\\:]', "", str(cfg.get("name", "")).strip())[:30] or "Pet"
    def hexcolor(v):
        v = str(v or "").strip()
        return ("#" + v.lstrip("#")).upper() if re.fullmatch(r"#?[0-9A-Fa-f]{6}", v) else None
    animal = str(cfg.get("animal", "fox")).lower()
    size = cfg.get("size", 110)
    try:
        size = max(70, min(200, int(size)))
    except (TypeError, ValueError):
        size = 110
    def strings(v):
        return [str(x).strip() for x in (v or []) if str(x).strip()] if isinstance(v, list) else []
    folders = [f for f in strings(cfg.get("projectsFolders")) if f.lower() not in ("none", "no")]
    out = {
        "name": name,
        "owner": str(cfg.get("owner", "")).strip(),
        "personality": str(cfg.get("personality", "")).strip() or f"{name} is a friendly, curious desktop pet.",
        "greeting": str(cfg.get("greeting", "")).strip() or f"Hi! I'm {name}.",
        "skills": strings(cfg.get("skills"))[:6],
        "projectsFolders": folders,
        "projects": [],
        "sprite": "",
        "size": size,
        "animal": animal if animal in ANIMALS else "fox",
        "idleLines": strings(cfg.get("idleLines"))[:8] or ["Hi!", "Double-click me to chat."],
        "webSearch": bool(cfg.get("webSearch", True)),
        "shareMemory": bool(cfg.get("shareMemory", True)),
        "wander": bool(cfg.get("wander", True)),
    }
    for key in ("color", "belly"):
        if hexcolor(cfg.get(key)):
            out[key] = hexcolor(cfg.get(key))
    return out, str(cfg.get("sprite", "") or "").strip()


def main():
    claude = find_claude()
    if not claude:
        print("Claude Code isn't installed, so we'll use the quick questions instead.", file=sys.stderr)
        sys.exit(2)
    guide = Guide(claude)
    print("\n🐾  Let's design your pet. Answer in your own words; type 'done' to wrap up, or 'quit' to stop.\n")
    try:
        reply = guide.say("Hi! I'd like to make a desktop pet.")
    except Exception as e:
        print(f"Couldn't reach Claude ({e}).\nTip: run ./connect-claude.command or sign in with `claude` first. Using the quick questions instead.\n", file=sys.stderr)
        sys.exit(2)

    for _ in range(25):
        m = re.search(r"<pet>(.*?)</pet>", reply, re.S)
        visible = re.sub(r"<pet>.*?</pet>", "", reply, flags=re.S).strip()
        if visible:
            print(f"\n✨ {visible}\n")
        if m:
            try:
                cfg, sprite = clean(json.loads(m.group(1)))
            except json.JSONDecodeError:
                reply = guide.say("That <pet> block wasn't valid JSON. Please send it again, valid JSON only inside the tags.")
                continue
            break
        try:
            answer = input("you › ").strip()
        except EOFError:
            answer = "done"
        if answer.lower() in ("quit", "exit"):
            print("No pet made. Come back any time!")
            sys.exit(1)
        if answer.lower() == "done":
            answer = "That's everything. Please fill in sensible choices for anything we haven't covered and give me the final <pet> block now."
        reply = guide.say(answer or "(no answer, pick something fitting for me)")
    else:
        print("That ran long, so let's stop here. Run new-pet.command again any time.")
        sys.exit(1)

    original = cfg["name"]
    try:
        executable_name(original)
    except ValueError as error:
        sys.exit(str(error))
    folder = os.path.join(KIT, "pets", original)
    n = 2
    while os.path.lexists(folder):
        cfg["name"] = f"{original} {n}"
        folder = os.path.join(KIT, "pets", cfg["name"])
        n += 1
    os.makedirs(folder)
    if sprite:
        src = os.path.expanduser(sprite)
        if os.path.isfile(src) and src.lower().endswith(".png"):
            shutil.copy(src, os.path.join(folder, os.path.basename(src)))
            cfg["sprite"] = os.path.basename(src)
        else:
            print(f"(Couldn't find the picture {sprite}; using the drawn look for now. Add it to pet.json later.)")
    with open(os.path.join(folder, "pet.json"), "w") as f:
        json.dump(cfg, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print(f"Saved {os.path.relpath(folder, KIT)}/pet.json")
    if os.environ.get("PETKIT_RESULT"):
        with open(os.environ["PETKIT_RESULT"], "w") as f:
            f.write(folder)


if __name__ == "__main__":
    main()
