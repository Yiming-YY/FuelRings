"""Install a signed FuelRings build, retaining the previous bundle until launch."""
import ctypes
import os
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
DIST = ROOT / "dist/FuelRings.app"
WIDGET = "Contents/PlugIns/FuelRingsWidget.appex"
LSREGISTER = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
PLUGIN = "/usr/bin/pluginkit"


def run(*args, required=True, cwd=None):
    result = subprocess.run(args, capture_output=True, cwd=cwd)
    if required and result.returncode:
        raise RuntimeError(f"{Path(args[0]).name} failed (exit {result.returncode}).")
    return result.stdout


def destination(raw):
    path = Path(raw)
    if not path.is_absolute() or path.suffix != ".app" or {".", ".."} & set(raw.split("/")):
        raise ValueError("DEST_APP must be an absolute .app path without traversal.")
    for part in (*reversed(path.parents), path):
        if part.is_symlink():
            if str(part) in ("/tmp", "/var") and os.readlink(part) == "private" + str(part):
                continue
            raise ValueError("Refusing a symbolic link in DEST_APP.")
    if not path.parent.is_dir() or not os.access(path.parent, os.W_OK):
        raise ValueError("Installation directory is missing or not writable.")
    return path


def signer(bundle):
    run("/usr/bin/codesign", "--verify", "--deep", "--strict", "-R=anchor apple generic", bundle)
    with tempfile.TemporaryDirectory() as folder:
        run("/usr/bin/codesign", "--display", "--extract-certificates", bundle, cwd=folder)
        return (Path(folder) / "codesign0").read_bytes()


def identity(app):
    def metadata(bundle, name, kind):
        contents = bundle / "Contents"
        plist = contents / "Info.plist"
        binary = contents / "MacOS" / name
        if (any(p.is_symlink() for p in (bundle, contents, plist, binary.parent, binary))
                or not plist.is_file() or not binary.is_file()):
            raise ValueError("Missing or redirected FuelRings files. Refusing replacement.")
        with plist.open("rb") as stream:
            info = plistlib.load(stream)
        if (not isinstance(info, dict) or info.get("CFBundleName") != name
                or info.get("CFBundleExecutable") != name or info.get("CFBundlePackageType") != kind):
            raise ValueError("Unrecognized FuelRings bundle. Refusing replacement.")
        return info

    host = metadata(app, "FuelRings", "APPL")
    widget = app / WIDGET
    if widget.parent.is_symlink():
        raise ValueError("Refusing a redirected PlugIns directory.")
    extension = metadata(widget, "FuelRingsWidget", "XPC!")
    bundle_id = host["CFBundleIdentifier"]
    group = host["FuelRingsAppGroupID"]
    widget_id = run("/usr/libexec/PlistBuddy", "-c", "Print :CFBundleIdentifier",
                    widget / "Contents/Info.plist").decode().strip()
    if (not re.fullmatch(r"[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.FuelRings", bundle_id)
            or widget_id != bundle_id + ".widget"
            or not group or group != extension.get("FuelRingsAppGroupID")
            or extension["NSExtension"]["NSExtensionPointIdentifier"] != "com.apple.widgetkit-extension"):
        raise ValueError("Invalid FuelRings app, widget or App Group identifiers.")
    certificate = signer(app)
    if not certificate or signer(widget) != certificate:
        raise ValueError("The app and widget must have the same signing certificate.")
    return widget_id, group, certificate


def rename(source, target, *, exchange):
    # A first install must never silently turn into an overwrite.
    renamex = ctypes.CDLL(None, use_errno=True).renamex_np
    renamex.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_uint]
    renamex.restype = ctypes.c_int
    rename_swap, rename_excl = 0x02, 0x04
    if renamex(os.fsencode(source), os.fsencode(target), rename_swap if exchange else rename_excl):
        raise OSError(ctypes.get_errno(), "Atomic application replacement failed.")


def register(app, widget_id):
    run(LSREGISTER, "-f", "-R", "-trusted", app)
    run(PLUGIN, "-a", app / WIDGET)
    run(PLUGIN, "-e", "use", "-i", widget_id)


def install(raw):
    target = destination(raw)
    if not DIST.is_dir():
        raise ValueError("Missing dist/FuelRings.app. Run ./scripts/build_app.sh first.")
    print("Verifying FuelRings and its widget...")
    expected = identity(DIST)
    widget_id = expected[0]
    try:
        old = target.lstat()
    except FileNotFoundError:
        old = None
    if old:
        if os.path.samestat(old, DIST.stat()):
            raise ValueError("DEST_APP must be different from the build.")
        if identity(target) != expected:
            raise ValueError("Different app, App Group or signing certificate. "
                             "Keep the existing app and check your build settings.")

    folder = Path(tempfile.mkdtemp(prefix=".FuelRings-install.", dir=target.parent))
    staged = folder / "FuelRings.app"
    # Once the swap starts, only delete a bundle we have positively identified.
    cleanup = True
    try:
        print("Staging and verifying the copy...")
        run("/usr/bin/ditto", DIST, staged)
        if identity(staged) != expected:
            raise ValueError("Staged copy does not match the verified build.")
        new = staged.lstat()
        destination(raw)
        if old and (not os.path.samestat(old, target.lstat()) or identity(target) != expected):
            raise ValueError("Installation target changed during staging.")
        cleanup = False
        try:
            rename(staged, target, exchange=bool(old))
        except OSError:
            cleanup = os.path.samestat(new, staged.lstat())
            raise
        if old and not os.path.samestat(old, staged.lstat()):
            raise RuntimeError("Unexpected bundle during swap. Inspect the backup before continuing.")
        try:
            print("Registering FuelRings and its widget...")
            run("/usr/bin/killall", "FuelRings", "FuelRingsWidget", required=False)
            for copy in (staged, ROOT / ".build/xcode/Build/Products/Release/FuelRings.app", DIST):
                if (copy / WIDGET).is_dir():
                    run(PLUGIN, "-r", copy / WIDGET, required=False)
            register(target, widget_id)
            run("/usr/bin/killall", "chronod", "NotificationCenter", required=False)
            time.sleep(1)
            run("/usr/bin/open", target)
            for copy in (staged, ROOT / ".build/xcode/Build/Products/Release/FuelRings.app", DIST):
                if (copy / WIDGET).is_dir():
                    run(LSREGISTER, "-u", copy, required=False)
        except BaseException:
            print("Installation failed. Restoring the previous state...", file=sys.stderr)
            if not os.path.samestat(new, target.lstat()):
                raise RuntimeError("Destination changed. Automatic rollback stopped.")
            if old:
                if not os.path.samestat(old, staged.lstat()):
                    raise RuntimeError("Backup changed. Automatic rollback stopped.")
                rename(staged, target, exchange=True)
                if not os.path.samestat(old, target.lstat()):
                    raise RuntimeError("Could not confirm the restored app.")
                cleanup = os.path.samestat(new, staged.lstat())
                try:
                    register(target, widget_id)
                except (RuntimeError, OSError) as error:
                    raise RuntimeError("Previous app restored, but registration failed. "
                                       "Open it in Finder and check the widget gallery.") from error
            else:
                run(PLUGIN, "-r", target / WIDGET, required=False)
                run(LSREGISTER, "-u", target, required=False)
                rename(target, staged, exchange=False)
                cleanup = os.path.samestat(new, staged.lstat())
            raise
        if not os.path.samestat(new, target.lstat()) or (old and not os.path.samestat(old, staged.lstat())):
            raise RuntimeError("Installed app or backup changed before cleanup.")
        cleanup = True
    finally:
        if cleanup:
            shutil.rmtree(folder)
        else:
            print(f"Automatic cleanup stopped. Keep {folder} and inspect its contents. "
                  "If it contains the previous FuelRings.app, restore it in Finder "
                  f"to {target} after checking both copies.", file=sys.stderr)
    print("FuelRings installed.")


if __name__ == "__main__":
    try:
        install(os.environ.get("DEST_APP", "/Applications/FuelRings.app"))
    except (OSError, RuntimeError, ValueError, KeyError, TypeError, plistlib.InvalidFileException) as error:
        sys.exit(f"ERROR: {error}")
