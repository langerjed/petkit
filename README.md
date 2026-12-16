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
  <img src="docs/images/pets.gif" alt="Sol the lion roaring, while Ember the fox, Mochi the bunny, Bramble the bear and Pebble the penguin breathe, blink and hop" width="80%">
</p>

---

## What a pet does

| | |
|---|---|
| 🦊 **A real little animal** | Pick a fox, cat, bunny, bear, panda, penguin, frog, mouse or lion, or bring your own animated art. It breathes, blinks, wanders and does a trick when you click it |
| 🪄 **Designed by chatting** | Claude interviews you about what the pet is for, its skills, personality and look, then builds it |
| 💬 **Chats in character** | Double-click for a chat window. It talks the way you described |
| 📁 **Knows your projects** | Point it at your code folders. It reads each project's `PROJECT_CONTEXT.md` or `README.md` to answer "what's going on in X?". |
| 🌐 **Searches the web** | News, scores, docs, prices: anything current, with sources. |
| 🧠 **Remembers** | All PetKit pets on your Mac share one memory, so you never repeat yourself. |
| 🔒 **Hands off** | Pets **only read**. They can't edit files, run commands or open your secrets. |
| 🪶 **Light** | About 2–3% CPU while idle, and it stops completely while your screen is locked. |

<p align="center"><img src="docs/images/chat.png" alt="The chat window: Pebble the penguin answering a question about this week's space news" width="52%"></p>

---

## How hard is this to set up?

**Honest answer: medium.** If you've used Terminal before, it takes about 10 minutes. If you haven't, budget 20–30 minutes; most of that is waiting for downloads. There's no app to download yet: you build your pet on your own Mac. That's what lets you customise everything, and it's why macOS doesn't warn about an unknown developer.

| You need | Why | Effort |
|---|---|---|
| A Mac with **macOS 13+** | Pets are native macOS apps (Swift + AppKit). No Windows or Linux. | Nothing to do |
| **Apple Command Line Tools** | Provides `swiftc`, which builds your pet | One command and about a 1 GB download: `xcode-select --install` |
| **Claude Code**, signed in | It's your pet's brain | Install from [claude.com/claude-code](https://claude.com/claude-code), then run `claude` once to sign in |
| A **Claude plan** (Pro or Max) **or an Anthropic Console account** | Every chat message uses your Claude usage | You probably have one already if you use Claude Code |
| A little comfort with **Terminal** | You run `./new-pet.command` and chat with it | Copy-paste level |

Things that might trip you up:
- **"swiftc not found":** Command Line Tools aren't installed yet. Run `xcode-select --install` and wait for it to finish.
- **"I can't find Claude Code":** install it, or open the Claude desktop app once (pets also find the copy that comes with the app).
- **"Failed to authenticate" a few weeks later:** normal Claude logins expire. Run `./connect-claude.command` once to give your pets a key that lasts about a year (details below).
- **Cost:** the setup interview uses Sonnet and costs a few cents' worth of usage. Pet answers use Claude Opus by default. Set `"model": "sonnet"` or `"model": "haiku"` in `pet.json` for cheaper, faster replies.

---

## Quick start

```bash
git clone https://github.com/langerjed/petkit.git
cd petkit
./new-pet.command
```

**Claude interviews you and designs your pet.** It asks what the pet is for, what to call it, how it talks, how it should look, which folders it may read, and whether it can search the web or remember chats. One question at a time, with examples to pick from:

```text
✨ Yay, let's make one! 🐾 First up: what do you want your pet to be good at?
   - Keeping me company while I code
   - Explaining my projects and READMEs
   - Fetching news and web info
you › a study buddy for chemistry, and science news

✨ Ooh, a science-loving sidekick! What should your pet be called?
you › Quark
   …
✨ Here's Quark so far:
   Focus: chemistry study buddy and science news
   Personality: nerdy and encouraging, with lots of science puns
   Look: a small purple frog
   Web search: yes · Remembers chats: yes · Wanders around: yes
   Would you like to change anything, or shall I make Quark?
you › looks great
```

Then it writes `pets/Quark/pet.json`, builds `~/Applications/Quark.app` and starts it. 🎉 Type `done` at any point to let Claude fill in the rest.

The interview talks only. Claude has no tools during setup, and the script writes the file itself. If Claude isn't set up yet, or you run `./new-pet.command --quick`, you get a handful of plain questions instead.

Or start with one of the example pets: **Sol** the lion (hand-drawn animated art), **Ember** the fox, **Mochi** the bunny, **Bramble** the bear or **Pebble** the penguin:

```bash
./build-pet.command pets/Sol
open ~/Applications/Sol.app
```

### Using your pet

| Do this | What happens |
|---|---|
| **Click** | It hops and says one of its lines |
| **Double-click** | Opens or closes the chat window |
| **Drag** | Moves it along the screen, or onto another display (it stays there) |
| **Right-click** | Talk, New Conversation, Projects ▸ (ask about one or open its folder), Hop, Wander Around, Start at Login, Quit |

**Quit** is instant: your pet says bye and runs off the edge of the screen.

**Start at login:** right-click → **Start at Login**. It adds a small login item (`~/Library/LaunchAgents/local.petkit.<name>.plist`) that also restarts the pet if it ever crashes. Click it again to turn it off.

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
  "animal": "bunny",
  "belly": "#FFFFFF",
  "size": 110,
  "skills": ["planning my week", "explaining my code gently"],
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
| `animal` | `fox` | `fox`, `cat`, `bunny`, `bear`, `panda`, `penguin`, `frog`, `mouse` or `lion` |
| `color`, `belly` | the animal's own | Recolour the animal's body and belly/muzzle (`#RRGGBB`) |
| `frames` | none | Your own animated art: `{"idle": [...], "walk": [...], "trick": [...]}`, lists of PNGs next to `pet.json` (see below) |
| `frameRate` | `10` | Frames per second for `walk` and `trick` |
| `sprite` | none | A single PNG of your own, if you don't have frames |
| `size` | `110` | Height in points |
| `skills` | none | What the pet is mainly for, e.g. `["explain my code", "space news"]`. It leans into these |
| `idleLines` | a few defaults | What it says when you click it |
| `webSearch` | `true` | Lets it search the web and open pages |
| `shareMemory` | `true` | Set to `false` to skip the shared log. Use New Conversation to clear this pet’s own session. |
| `wander` | `true` | Walks around on its own now and then |
| `model` | `claude-opus-5-5` | Any Claude Code model name, e.g. `sonnet` or `haiku` |
| `keychainService` | `PetKit - Claude token` | Which Keychain item holds the pet's Claude token |

<p align="center"><img src="docs/images/animals.png" alt="The nine drawn animals, fox, cat, bunny, bear, panda, penguin, frog, mouse and lion, plus Sol made from his own art" width="95%"></p>

Every drawn animal breathes, blinks, sways its tail and moves its feet when it walks.

After editing, rebuild and restart:
```bash
./build-pet.command pets/Mochi
```
Running `./build-pet.command` with no arguments rebuilds every pet in `pets/`. The engine compiles once per run. PetKit validates the configuration and referenced pictures before replacing an app. If a different app already uses the name, choose a new name in `pet.json`.

To try a build without installing or launching anything, run `PETKIT_NO_INSTALL=1 ./build-pet.command`. Each app appears in its pet’s `build/` folder. The same option works with `./new-pet.command --quick`.

Git ignores new pet folders by default because they can contain personal details. The five example folders are tracked, so copy an example to a new folder before adding personal details.

**Your own art:** put PNGs (transparent background) next to `pet.json` and list them under `frames`. This is how Sol works:
```json
"frames": {
  "idle":  ["sol-action-00.png", "sol-action-01.png"],
  "walk":  ["sol-prance-0.png", "sol-prance-1.png", "sol-prance-2.png", "sol-prance-3.png", "sol-prance-4.png", "sol-prance-5.png"],
  "trick": ["sol-roar-00.png", "sol-roar-01.png", "sol-roar-02.png", "sol-roar-03.png", "sol-roar-04.png", "sol-roar-05.png", "sol-roar-06.png", "sol-roar-07.png"]
},
"frameRate": 10
```
- **`idle`:** the resting frame. A second frame is used for blinking.
- **`walk`:** loops while the pet walks.
- **`trick`:** plays when you click the pet, or choose **Do a Trick** from its menu.

Only have one picture? Use `"sprite": "me.png"`, and it still breathes, hops and squashes. Preview any pet without opening a window:
```bash
~/Applications/Sol.app/Contents/MacOS/Sol --snapshot /tmp/sol && open /tmp/sol
```

**Several pets at once:** make as many as you like. They run side by side and share one memory, so what you tell Sol, Ember knows too.

**Going further:** the drawn animals are in [`engine/Critters.swift`](engine/Critters.swift), the window and movement in [`engine/PetApp.swift`](engine/PetApp.swift); the brain and chat window are in [`engine/PetKit.swift`](engine/PetKit.swift). Both are plain Swift with no dependencies.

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
 ├─ PetShell.swift ─ one copy at a time, sleep/lock pause, multiple displays, start at login
 ├─ PetApp.swift  ── window at the bottom of the screen, animation, speech bubble, menu
 ├─ Critters.swift ─ the nine drawn animals (or your own frames)
 └─ PetKit.swift  ── chat window ──► claude -p  (Claude Code, headless)
                                      ├─ tools: Read · Grep · Glob · WebSearch · WebFetch
                                      ├─ your pet.json personality + project list + shared memory
                                      └─ guard hook ── blocks secrets and every other tool
```

- **The build** joins the four engine files and compiles them with `swiftc` into a small app bundle. Your `pet.json` and pictures go inside the app. No Xcode project, no packages.
- **Each message** runs Claude Code once in the background, resuming the same conversation. New Conversation starts fresh.
- **CPU:** the pet redraws at 60 fps only while something is moving and drops to 12 fps when calm. It stops entirely while your screen is asleep or locked, or while the Mac sleeps.
- **Tests:** `./tests/run-tests.sh` checks the safety guard, pet.json parsing, memory, projects and the app plumbing (CI runs it too).
- **Try the brain from Terminal:**
  ```bash
  ~/Applications/Ember.app/Contents/MacOS/Ember --ask "What's new in tech today?"
  ```

Privacy and the safety guard are described in [SECURITY.md](SECURITY.md). The shared log lives in `~/Library/Application Support/PetKit/memory.jsonl`. When sharing is on, recent exchanges go to Claude with your question. The read-only guard blocks common credential paths on a best-effort basis.

---

## Uninstall

1. Quit the pet (right-click → Quit).
2. If you turned on Start at Login, turn it off first (or delete `~/Library/LaunchAgents/local.petkit.<name>.plist`).
3. Delete `~/Applications/<Name>.app`.
4. Delete `~/Library/Application Support/PetKit/<Name>`. To remove everything, including shared memory, delete the whole `PetKit` folder.
5. Optional: delete the "PetKit - Claude token" item in Keychain Access.

## FAQ

**Can my pet change my code or run commands?** No. It has no tools for that, and the guard blocks anything else. It can tell you what to change.

**Does it work without Claude?** The pet itself (walking, hopping, menus) does. The chat needs Claude Code.

**Will it slow down my Mac?** It idles at a few percent of one CPU core and uses about 80 MB of memory.

**Why isn't there a downloadable app?** Building locally means you can customise everything and there's no unsigned-app warning. A signed release may come later.

## Contributing

PRs welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). The one rule: pets stay read-only.

## License

[MIT](LICENSE)
