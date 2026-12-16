"""Validate pet folders, compile the common engine once, and stage complete app bundles."""
import json
import math
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile

KIT = Path(__file__).resolve().parents[1]
SOURCES = ("PetShell.swift", "PetKit.swift", "Critters.swift", "PetApp.swift")


def executable_name(name):
    if not isinstance(name, str) or re.search(r'[/\\:\x00-\x1f\x7f]', name):
        raise ValueError("Use a pet name without slashes, colons or control characters.")
    executable = re.sub("[^A-Za-z0-9]", "", name)
    if not executable or name != name.strip() or name.startswith("."):
        raise ValueError("Use a visible name with letters or numbers and no outer spaces.")
    return executable


def validate(folder):
    cfg = json.loads((folder / "pet.json").read_text(encoding="utf-8"))
    if not isinstance(cfg, dict):
        raise ValueError("pet.json must contain an object.")
    executable = executable_name(cfg.get("name"))
    if not isinstance(cfg.get("personality"), str) or not cfg["personality"].strip():
        raise ValueError("Give the pet a personality in pet.json.")
    for field in ("owner", "greeting", "animal", "belly", "color", "sprite", "model", "ears", "keychainService"):
        if field in cfg and not isinstance(cfg[field], str):
            raise ValueError(f"{field} must be text.")
    for field in ("wander", "webSearch", "shareMemory"):
        if field in cfg and not isinstance(cfg[field], bool):
            raise ValueError(f"{field} must be true or false.")
    for field in ("size", "frameRate"):
        value = cfg.get(field, 1)
        if type(value) not in (int, float) or not math.isfinite(value) or value <= 0:
            raise ValueError(f"{field} must be a positive number.")
    frames = cfg.get("frames", {})
    if not isinstance(frames, dict):
        raise ValueError("frames must map each action to a list of PNG names.")
    for items in [cfg.get(key, []) for key in ("skills", "projects", "projectsFolders", "idleLines")] + list(frames.values()):
        if not isinstance(items, list) or not all(isinstance(v, str) for v in items):
            raise ValueError("Skills, projects, idle lines and frame sets must each be lists of strings.")
    images = {image for sequence in frames.values() for image in sequence}
    if cfg.get("sprite"):
        images.add(cfg["sprite"])
    for image in images:
        src = folder / image
        if (src.name != image or src.suffix.lower() != ".png" or src.is_symlink()
                or not src.is_file() or not src.stat().st_size):
            raise ValueError(f"Expected a PNG next to pet.json for {image!r}.")
    return cfg["name"], executable, images


def check_destination(path, identifier):
    if not os.path.lexists(path):
        return
    try:
        with (path / "Contents/Info.plist").open("rb") as stream:
            installed = plistlib.load(stream)
        if not path.is_symlink() and installed.get("CFBundleIdentifier") == identifier:
            return
    except (OSError, ValueError, plistlib.InvalidFileException):
        pass
    raise ValueError(f"Another app or file already occupies {path}. Choose a different pet name.")


def replace_bundle(source, dest, identifier):
    # Keep the previous app until copying and signing have succeeded.
    dest.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent) as stage:
        ready = Path(stage) / "ready.app"
        previous = Path(stage) / "previous.app"
        shutil.copytree(source, ready)
        check_destination(dest, identifier)
        if dest.exists():
            dest.rename(previous)
        try:
            ready.rename(dest)
        except OSError:
            if previous.exists():
                previous.rename(dest)
            raise


def build(folders, install):
    plans = []
    seen = set()
    for folder in folders:
        try:
            name, executable, images = validate(folder)
        except ValueError as error:
            raise ValueError(f"{folder}/pet.json — {error}") from error
        identifier = "local.petkit." + executable.lower()
        if identifier in seen:
            raise ValueError(f"Duplicate app identifier for {name}. Choose different pet names.")
        seen.add(identifier)
        destinations = [folder / "build" / (name + ".app")]
        if install:
            destinations.append(Path.home() / "Applications" / (name + ".app"))
        for dest in destinations:
            check_destination(dest, identifier)
        plans.append((folder, name, executable, identifier, images, destinations))
    if not plans:
        raise ValueError("No pet folders found.")

    with tempfile.TemporaryDirectory() as temp:
        tmp = Path(temp)
        main = tmp / "main.swift"
        main.write_bytes(b"\n".join((KIT / "engine" / f).read_bytes() for f in SOURCES))
        print("Compiling the PetKit engine…", flush=True)
        subprocess.run(["swiftc", "-O", main, "-o", tmp / "engine", "-framework", "AppKit"], check=True)
        for folder, name, executable, identifier, images, destinations in plans:
            app = tmp / (name + ".app")
            contents = app / "Contents"
            resources = contents / "Resources"
            resources.mkdir(parents=True)
            (contents / "MacOS").mkdir()
            shutil.copy2(tmp / "engine", contents / "MacOS" / executable)
            for resource in images | {"pet.json"}:
                shutil.copy2(folder / resource, resources)
            info = dict(CFBundleName=name, CFBundleDisplayName=name, CFBundleExecutable=executable,
                        CFBundleIdentifier=identifier, CFBundlePackageType="APPL",
                        CFBundleShortVersionString="1.0", LSMinimumSystemVersion="13.0",
                        LSUIElement=True, NSHighResolutionCapable=True)
            (contents / "Info.plist").write_bytes(plistlib.dumps(info))
            subprocess.run(["codesign", "--force", "--sign", "-", app], check=True)
            for dest in destinations:
                replace_bundle(app, dest, identifier)
            print(f"Built {destinations[-1]}" + ("" if install else " (not installed)"))


if __name__ == "__main__":
    folders = [Path(arg).resolve() for arg in sys.argv[1:]] or sorted(
        folder for folder in (KIT / "pets").iterdir() if folder.is_dir() and not folder.name.startswith("."))
    try:
        build(folders, not os.environ.get("PETKIT_NO_INSTALL"))
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
