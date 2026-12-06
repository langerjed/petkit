# Contributing

Thanks for helping! PetKit is deliberately small: two Swift files, three shell scripts, no dependencies.

## Layout
- `engine/PetKit.swift`: config (`pet.json`), the Claude brain, the safety guard, shared memory, the chat window.
- `engine/PetApp.swift`: the pet window, drawing, animation, speech bubble, menu, `--snapshot` render modes.
- `setup/interview.py`: the Claude-guided setup behind `new-pet.command` (Claude gets no tools; the script writes `pet.json`).
- `build-pet.command`: joins the two engine files into one `main.swift` and compiles with `swiftc`. No Xcode project.

## Before opening a PR
1. Build every example pet:
   ```bash
   PETKIT_NO_INSTALL=1 ./build-pet.command
   ```
2. Check the pet renders:
   ```bash
   pets/Pip/build/Pip.app/Contents/MacOS/Pip --snapshot /tmp/pip
   ```
   Then look at the PNGs.
3. If you touched the brain, ask a real question:
   ```bash
   pets/Pip/build/Pip.app/Contents/MacOS/Pip --ask "hi"
   ```
4. If the look changed, refresh the README images with `./tools/render-images.command` (needs Pillow).

CI runs the build, the render smoke test, and guard checks on every push.

## Ground rules
- **The brain stays read-only.** PRs that give pets write or shell tools won't be merged. Pets that change things belong in a fork, with their own safety design.
- Keep new `pet.json` fields optional, with sensible defaults.
- Keep CPU low. Draw at full frame rate only while something moves (see `setFrameRate`).
- Never commit tokens, keys or personal paths.
