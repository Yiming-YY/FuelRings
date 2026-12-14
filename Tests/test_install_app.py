"""Run with python3 -B -m unittest discover -s Tests on macOS."""
import contextlib
import importlib.util
import io
from pathlib import Path
import plistlib
import shutil
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    "installer", Path(__file__).resolve().parents[1] / "scripts/install_app.py"
)
installer = importlib.util.module_from_spec(spec)
spec.loader.exec_module(installer)


class InstallTests(unittest.TestCase):
    """Exercise real same-volume swaps. Never run macOS registration or process commands."""

    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name).resolve()
        self.dist = self.root / "dist/FuelRings.app"
        self.app = self.root / "Custom Name.app"
        self.make_app(self.dist, "new")
        self.make_app(self.app, "old")
        self.commands = []
        self.errors = io.StringIO()
        self.fail = None
        for obj, name, value in [
            (installer, "DIST", self.dist), (installer, "ROOT", self.root),
            (installer, "run", self.command), (installer.time, "sleep", lambda _: None),
        ]:
            replacement = patch.object(obj, name, value)
            replacement.start()
            self.addCleanup(replacement.stop)

    def make_app(self, app, version):
        for bundle, name, kind in [(app, "FuelRings", "APPL"),
                                   (app / installer.WIDGET, "FuelRingsWidget", "XPC!")]:
            contents = bundle / "Contents"
            (contents / "MacOS").mkdir(parents=True)
            (contents / "MacOS" / name).write_text(version)
            (contents / "signer").write_bytes(b"test certificate")
            info = dict(CFBundleName=name, CFBundleExecutable=name, CFBundlePackageType=kind,
                        CFBundleIdentifier="test.FuelRings", FuelRingsAppGroupID="test.shared")
            if kind == "XPC!":
                info["CFBundleIdentifier"] += ".widget"
                info["NSExtension"] = {"NSExtensionPointIdentifier": "com.apple.widgetkit-extension"}
            (contents / "Info.plist").write_bytes(plistlib.dumps(info))

    def command(self, tool, *args, required=True, cwd=None):
        name = Path(tool).name
        self.commands.append(name)
        if self.fail == name and required:
            self.fail = None
            raise RuntimeError("simulated failure")
        if name == "ditto":
            shutil.copytree(*args)
        elif name == "PlistBuddy":
            return plistlib.loads(args[-1].read_bytes())["CFBundleIdentifier"].encode()
        elif name == "codesign" and "--display" in args:
            shutil.copyfile(args[-1] / "Contents/signer", Path(cwd) / "codesign0")
        return b""

    def install(self, target=None):
        with contextlib.redirect_stderr(self.errors), contextlib.redirect_stdout(io.StringIO()):
            installer.install(str(target or self.app))

    def version(self, app):
        return (app / "Contents/MacOS/FuelRings").read_text()

    def assert_clean(self):
        self.assertEqual(list(self.root.glob(".FuelRings-install.*")), [])

    def test_custom_path_update(self):
        self.install()
        self.assertEqual(self.version(self.app), "new")
        self.assertIn("open", self.commands)
        self.assert_clean()

    def test_first_install(self):
        target = self.root / "First.app"
        self.install(target)
        self.assertEqual(self.version(target), "new")
        self.assert_clean()

    def test_refuses_unsafe_paths(self):
        link = self.root / "link.app"
        link.symlink_to(self.app)
        parent = self.root / "redirect"
        parent.symlink_to(self.root)
        for path in ["relative.app", self.root, self.dist, link, parent / self.app.name,
                     self.root / "dist/../Custom Name.app"]:
            with self.subTest(path=path), self.assertRaises(ValueError):
                self.install(path)
        self.assertEqual(self.version(self.app), "old")
        self.assertNotIn("ditto", self.commands)

    def test_wrong_bundle_or_group(self):
        for bundle, key in [(self.app, "CFBundleName"), (self.app, "CFBundleIdentifier"),
                            (self.app / installer.WIDGET, "CFBundleIdentifier"),
                            (self.app / installer.WIDGET, "FuelRingsAppGroupID")]:
            plist = bundle / "Contents/Info.plist"
            original = plist.read_bytes()
            plist.write_bytes(plistlib.dumps({**plistlib.loads(original), key: "Other"}))
            with self.subTest(key=key), self.assertRaises(ValueError):
                self.install()
            self.assertEqual(self.version(self.app), "old")
            plist.write_bytes(original)
        self.assertNotIn("ditto", self.commands)

    def test_non_app_directory_and_redirected_contents_are_preserved(self):
        other = self.root / "Unrelated.app"
        other.mkdir()
        marker = other / "user-file"
        marker.write_text("keep")
        with self.assertRaises(ValueError):
            self.install(other)
        (other / "Contents").symlink_to(self.app / "Contents")
        with self.assertRaises(ValueError):
            self.install(other)
        self.assertEqual(marker.read_text(), "keep")
        self.assertNotIn("ditto", self.commands)

    def test_staged_copy_with_changed_identity_never_installed(self):
        def damaged_copy(tool, *args, **kwargs):
            result = self.command(tool, *args, **kwargs)
            if tool == "/usr/bin/ditto":
                (args[-1] / "Contents/signer").write_bytes(b"unexpected")
            return result

        with patch.object(installer, "run", damaged_copy), self.assertRaises(ValueError):
            self.install()
        self.assertEqual(self.version(self.app), "old")
        self.assertNotIn("killall", self.commands)
        self.assert_clean()

    def test_first_install_does_not_replace_late_arrival(self):
        target = self.root / "First.app"
        rename = installer.rename

        def concurrent_install(source, destination, *, exchange):
            self.make_app(destination, "concurrent")
            rename(source, destination, exchange=exchange)

        with patch.object(installer, "rename", concurrent_install), self.assertRaises(OSError):
            self.install(target)
        self.assertEqual(self.version(target), "concurrent")
        self.assert_clean()

    def test_other_certificate_or_mismatched_widget(self):
        for bundle in [self.app / installer.WIDGET, self.app]:
            (bundle / "Contents/signer").write_bytes(b"other certificate")
            with self.assertRaises(ValueError):
                self.install()
            self.assertEqual(self.version(self.app), "old")
        self.assertNotIn("ditto", self.commands)

    def test_signature_or_copy_failure(self):
        for self.fail in ("codesign", "ditto"):
            with self.assertRaises(RuntimeError):
                self.install()
            self.assertEqual(self.version(self.app), "old")
            self.assert_clean()
        self.assertNotIn("killall", self.commands)

    def test_registration_and_launch_failures_restore_old_app(self):
        for self.fail in ("lsregister", "pluginkit", "open"):
            self.commands.clear()
            with self.assertRaises(RuntimeError):
                self.install()
            self.assertEqual(self.version(self.app), "old")
            self.assertEqual(self.commands.count("lsregister"), 2)
            self.assert_clean()

    def test_first_install_failure_undoes_installation(self):
        target = self.root / "First.app"
        self.fail = "open"
        with self.assertRaises(RuntimeError):
            self.install(target)
        self.assertFalse(target.exists())
        self.assert_clean()

    def test_failed_reregistration_does_not_swap_back_to_broken_build(self):
        with patch.object(installer, "register", side_effect=RuntimeError("failed")):
            with self.assertRaisesRegex(RuntimeError, "Previous app restored"):
                self.install()
        self.assertEqual(self.version(self.app), "old")
        self.assert_clean()

    def test_failed_rollback_retains_backup(self):
        rename = installer.rename

        def fail_restore(source, target, *, exchange):
            if self.version(source) == "old":
                raise OSError("simulated rollback failure")
            rename(source, target, exchange=exchange)

        self.fail = "open"
        with patch.object(installer, "rename", fail_restore), self.assertRaises(OSError):
            self.install()
        backup, = self.root.glob(".FuelRings-install.*/FuelRings.app")
        self.assertEqual(self.version(backup), "old")
        self.assertIn(str(backup.parent), self.errors.getvalue())
        self.assertIn("Finder", self.errors.getvalue())
