# Contributing

Thanks for helping! PetKit is deliberately small: four Swift files, shell entry points and Python standard library helpers.

## Layout
- `engine/PetShell.swift`: app plumbing with no pet in it: single instance, sleep/lock pause, multiple displays, Start at Login.
- `engine/PetKit.swift`: config (`pet.json`), the Claude brain, the safety guard, shared memory, the chat window.
- `engine/Critters.swift`: the drawn animals (one renderer, a `Species` per animal). Adding an animal = a new case in `Species.named`.
- `engine/PetApp.swift`: the pet window, drawing, animation, speech bubble, menu, `--snapshot` render modes.
- `setup/interview.py`: the Claude-guided setup behind `new-pet.command` (Claude gets no tools; the script writes `pet.json`).
- `tests/`: `run-tests.sh` compiles the engine (without the window code) with `PetKitTests.swift` and runs it in a temporary folder.
- `build-pet.command` runs `setup/build.py`, which validates each config, compiles the engine once and signs each app locally. The build tests use temporary folders.

## Before opening a PR
0. Run the tests with `./tests/run-tests.sh`
1. Build every example pet:
   ```bash
   PETKIT_NO_INSTALL=1 ./build-pet.command
   ```
2. Check the pet renders:
   ```bash
   pets/Ember/build/Ember.app/Contents/MacOS/Ember --snapshot /tmp/ember
   pets/Ember/build/Ember.app/Contents/MacOS/Ember --snapshot-animals /tmp/animals   # every drawn animal
   ```
   Then look at the PNGs.
3. If you touched the brain, ask a real question:
   ```bash
   pets/Ember/build/Ember.app/Contents/MacOS/Ember --ask "hi"
   ```
4. If the look changed, refresh the README images with `./tools/render-images.command` (needs Pillow).

CI runs the tests, the build, the render smoke test, and guard checks on every push.

## Ground rules
- **The brain stays read-only.** PRs that give pets write or shell tools won't be merged. Pets that change things belong in a fork, with their own safety design.
- Keep new `pet.json` fields optional, with sensible defaults.
- Keep CPU low. Draw at full frame rate only while something moves (see `setFrameRate`).
- Never commit tokens, keys or personal paths.

New pet folders are ignored. To contribute an example, clear personal fields and add its folder to the exceptions in `.gitignore`.
