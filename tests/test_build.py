"""Exercise validation and replacement without installing or launching an app."""
import json
from pathlib import Path
import plistlib
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "setup"))
import build


class BundleTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.folder = Path(temp.name)
        self.config = {"name": "Fox & Finch", "personality": "Friendly"}

    def save(self, **changes):
        (self.folder / "pet.json").write_text(json.dumps({**self.config, **changes}))

    def test_invalid_names(self):
        for name in ("../Pip", "", "a/b", "🐾", ".hidden", "a\nb", "name:two", None):
            with self.subTest(name=name), self.assertRaises(ValueError):
                build.executable_name(name)

    def test_missing_art_and_invalid_options(self):
        for fields in ({"sprite": "../fox.png"}, {"frames": {"idle": ["missing.png"]}},
                       {"frameRate": -5}, {"webSearch": "false"}, {"personality": ""}):
            self.save(**fields)
            with self.subTest(fields=fields), self.assertRaises(ValueError):
                build.validate(self.folder)

    def test_keeps_unrelated_application(self):
        dest = self.folder / "Applications" / "Fox & Finch.app" / "Contents"
        dest.mkdir(parents=True)
        info = dest / "Info.plist"
        original = plistlib.dumps({"CFBundleIdentifier": "example.other"})
        info.write_bytes(original)
        self.save()
        with patch.object(Path, "home", return_value=self.folder), self.assertRaises(ValueError):
            build.build([self.folder], install=True)
        self.assertEqual(info.read_bytes(), original)

    def test_build_replaces_only_after_success(self):
        self.save()
        dest = self.folder / "build" / "Fox & Finch.app" / "Contents"
        dest.mkdir(parents=True)
        (dest / "Info.plist").write_bytes(plistlib.dumps({"CFBundleIdentifier": "local.petkit.foxfinch"}))
        old = dest / "marker"
        old.touch()
        with patch.object(build.subprocess, "run", side_effect=OSError()), self.assertRaises(OSError):
            build.build([self.folder], install=False)
        self.assertTrue(old.exists())

    def test_packages_only_declared_art(self):
        self.save(sprite="fox.png")
        (self.folder / "fox.png").write_bytes(b"fixture")
        (self.folder / "personal.png").touch()
        def fake_run(args, **kwargs):
            if args[0] == "swiftc":
                Path(args[args.index("-o") + 1]).touch()
        with patch.object(build.subprocess, "run", side_effect=fake_run):
            build.build([self.folder], install=False)
        dest = self.folder / "build" / "Fox & Finch.app" / "Contents"
        self.assertEqual(plistlib.loads((dest / "Info.plist").read_bytes())["CFBundleName"], "Fox & Finch")
        self.assertEqual({f.name for f in (dest / "Resources").iterdir()}, {"pet.json", "fox.png"})


if __name__ == "__main__":
    unittest.main()
