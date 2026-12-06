<p align="center">
  <img src="docs/images/hero.png" alt="PetKit: four desktop pets on a Mac screen next to a chat window" width="100%">
</p>

<p align="center">
  <b>Make your own desktop pet for macOS.</b><br>
  It lives at the bottom of your screen, knows your projects, searches the web,<br>
  and chats in its own personality. Powered by Claude. Read-only by design.
</p>

<p align="center">
  <a href="#quick-start">Quick start</a> ·
  <a href="#how-hard-is-this-to-set-up">How hard is setup?</a> ·
  <a href="#make-it-yours">Make it yours</a> ·
  <a href="#how-it-works">How it works</a> ·
  <a href="SECURITY.md">Security</a>
</p>

<p align="center">
  <img src="docs/images/pets.gif" alt="Pip, Mochi, Bramble and Nova breathing, blinking and hopping" width="80%">
</p>

---

## What a pet does

| | |
|---|---|
| 🐾 **Lives on your desktop** | Stands on the bottom edge of the screen, breathes, blinks, wanders, hops when you click it. You can drag it anywhere. |
| 💬 **Chats in character** | Double-click for a chat window. You write its personality in one sentence. |
| 📁 **Knows your projects** | Point it at your code folders. It reads each project's `PROJECT_CONTEXT.md` or `README.md` to answer "what's going on in X?". |
| 🌐 **Searches the web** | News, scores, docs, prices: anything current, with sources. |
| 🧠 **Remembers** | All PetKit pets on your Mac share one memory, so you never repeat yourself. |
| 🔒 **Hands off** | Pets **only read**. They can't edit files, run commands or open your secrets. |
| 🪶 **Light** | About 2–3% CPU while idle, and it stops completely while your screen is locked. |

<p align="center"><img src="docs/images/chat.png" alt="The chat window: Nova answering a question about this week's space news" width="52%"></p>

---

## How hard is this to set up?

**Honest answer: medium.** If you've used Terminal before, it takes about 10 minutes. If you haven't, budget 20–30 minutes; most of that is waiting for downloads. There's no app to download yet: you build your pet on your own Mac. That's what lets you customise everything, and it's why macOS doesn't warn about an unknown developer.

| You need | Why | Effort |
|---|---|---|
| A Mac with **macOS 13+** | Pets are native macOS apps (Swift + AppKit). No Windows or Linux. | Nothing to do |
| **Apple Command Line Tools** | Provides `swiftc`, which builds your pet | One command and about a 1 GB download: `xcode-select --install` |
| **Claude Code**, signed in | It's your pet's brain | Install from [claude.com/claude-code](https://claude.com/claude-code), then run `claude` once to sign in |
| A **Claude plan** (Pro or Max) **or an Anthropic Console account** | Every chat message uses your Claude usage | You probably have one already if you use Claude Code |
| A little comfort with **Terminal** | Building and editing `pet.json` | Copy-paste level |

Things that might trip you up:
- **"swiftc not found":** Command Line Tools aren't installed yet. Run `xcode-select --install` and wait for it to finish.
- **"I can't find Claude Code":** install it, or open the Claude desktop app once (pets also find the copy that comes with the app).
- **"Failed to authenticate" a few weeks later:** normal Claude logins expire. Run `./connect-claude.command` once to give your pets a key that lasts about a year (details below).
- **Cost:** answers use Claude Opus by default. Set `"model": "sonnet"` or `"model": "haiku"` in `pet.json` for cheaper, faster replies.

---

## Quick start

```bash
git clone https://github.com/langerjed/petkit.git
cd petkit
./new-pet.command
```

`new-pet.command` asks for:
- the pet's name
- your name
- a one-line personality
- a projects folder (optional)
- a colour
- an ear style

Then it builds your pet into `~/Applications/<Name>.app` and starts it. 🎉

Or start with one of the example pets:

```bash
./build-pet.command pets/Pip
open ~/Applications/Pip.app
```

### Using your pet

| Do this | What happens |
|---|---|
| **Click** | It hops and says one of its lines |
| **Double-click** | Opens or closes the chat window |
| **Drag** | Moves it along the screen |
| **Right-click** | Talk, New Conversation, Projects ▸ (ask about one or open its folder), Hop, Wander Around, Quit |

**Quit** is instant: your pet says bye and runs off the edge of the screen.

**Start at login:** open System Settings → General → Login Items and add `~/Applications/<Name>.app`.

---

## Make it yours

Everything about a pet lives in `pets/<Name>/pet.json`:

```json
{
  "name": "Mochi",
  "owner": "Sam",
  "personality": "A soft-spoken bunny: calm, encouraging and gently funny. Loves tidy plans and celebrates small wins.",
  "greeting": "Hello, friend. Ask me about your projects, the news, or anything.",
  "projectsFolders": ["~/Code"],
  "projects": ["~/Documents/thesis"],
  "color": "#F49AC1",
  "ears": "bunny",
  "size": 110,
  "idleLines": ["Hello, friend.", "Small steps count.", "Water break?"],
  "wander": true
}
```

| Field | Default | What it does |
|---|---|---|
| `name` | *(required)* | The pet's name, also used for the app name |
| `personality` | *(required)* | Who your pet is. A sentence or two is plenty |
| `owner` | "your human" | What the pet calls you |
| `greeting` | "Hi! I'm …" | First message in the chat window |
| `projectsFolders` | none | Folders whose sub-folders are your projects (skips names starting with `_` or `.`) |
| `projects` | none | Extra single project folders |
| `color` | `#F2A541` | Body colour for the drawn pet |
| `ears` | `cat` | `cat`, `bunny`, `bear`, `antenna` or `none` |
| `sprite` | none | A PNG next to `pet.json`, which replaces the drawn pet (transparent background, scaled to `size`) |
| `size` | `110` | Height in points |
| `idleLines` | a few defaults | What it says when you click it |
| `wander` | `true` | Walks around on its own now and then |
| `model` | `claude-opus-5-5` | Any Claude Code model name, e.g. `sonnet` or `haiku` |
| `keychainService` | `PetKit - Claude token` | Which Keychain item holds the pet's Claude token |

<p align="center"><img src="docs/images/ears.png" alt="The four ear styles: cat, bunny, bear and antenna" width="90%"></p>

After editing, rebuild and restart:
```bash
./build-pet.command pets/Mochi
```
Running `./build-pet.command` with no arguments rebuilds every pet in `pets/`.

**Your own art:** drop a PNG (for example `mochi.png`) next to `pet.json` and set `"sprite": "mochi.png"`. It gets the same breathing, hopping and squash animation. Preview it without opening a window:
```bash
~/Applications/Mochi.app/Contents/MacOS/Mochi --snapshot /tmp/mochi && open /tmp/mochi
```

**Several pets at once:** make as many as you like. They run side by side and share one memory, so what you tell Mochi, Bramble knows too.

**Going further:** the look and movement are in [`engine/PetApp.swift`](engine/PetApp.swift); the brain and chat window are in [`engine/PetKit.swift`](engine/PetKit.swift). Both are plain Swift with no dependencies.

---

## Giving your pets a long-lived Claude key

Normal Claude Code logins expire from time to time. To give your pets their own key that lasts about a year:

```bash
./connect-claude.command
```

1. Approve the browser window that opens.
2. Paste the token it prints. Your typing is hidden.

The token is stored only in your macOS Keychain, as "PetKit - Claude token", and every pet uses it automatically.

---

## How it works

```
 your pet (a tiny native app)
 ├─ PetApp.swift  ── window at the bottom of the screen, drawing, animation, menu
 └─ PetKit.swift  ── chat window ──► claude -p  (Claude Code, headless)
                                      ├─ tools: Read · Grep · Glob · WebSearch · WebFetch
                                      ├─ your pet.json personality + project list + shared memory
                                      └─ guard hook ── blocks secrets and every other tool
```

- **The build** joins the two engine files and compiles them with `swiftc` into a small app bundle. Your `pet.json` (and sprite) go inside the app. No Xcode project, no packages.
- **Each message** runs Claude Code once in the background, resuming the same conversation. New Conversation starts fresh.
- **CPU:** the pet redraws at 60 fps only while something is moving and drops to 12 fps when calm. It stops entirely while your screen is asleep or locked.
- **Try the brain from Terminal:**
  ```bash
  ~/Applications/Pip.app/Contents/MacOS/Pip --ask "What's new in tech today?"
  ```

Privacy and the safety guard are described in [SECURITY.md](SECURITY.md). Short version: pets only read, your personal Claude Code settings and plugins aren't loaded, secret files are blocked, and memory stays on your Mac (`~/Library/Application Support/PetKit/memory.jsonl`).

---

## Uninstall

1. Quit the pet (right-click → Quit).
2. Delete `~/Applications/<Name>.app`.
3. Delete `~/Library/Application Support/PetKit/<Name>`. To remove everything, including shared memory, delete the whole `PetKit` folder.
4. Optional: delete the "PetKit - Claude token" item in Keychain Access.

## FAQ

**Can my pet change my code or run commands?** No. It has no tools for that, and the guard blocks anything else. It can tell you what to change.

**Does it work without Claude?** The pet itself (walking, hopping, menus) does. The chat needs Claude Code.

**Will it slow down my Mac?** It idles at a few percent of one CPU core and uses about 80 MB of memory.

**Why isn't there a downloadable app?** Building locally means you can customise everything and there's no unsigned-app warning. A signed release may come later.

## Contributing

PRs welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). The one rule: pets stay read-only.

## License

[MIT](LICENSE)
