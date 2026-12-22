"""Verify a Homebrew installation or the payload of an expanded installer."""
import pathlib, subprocess, sys, plistlib

root = pathlib.Path(sys.argv[1])
expected = {"Bento", "BentoSnap", "BentoClip", "BentoBar", "BentoClean"}
assert root.is_dir(), f"Missing suite in {root}"
assert {app.stem for app in root.iterdir()} == expected, f"Unexpected contents in {root}"
for name in expected:
    app = root / (name + ".app")
    assert not app.is_symlink()
    macos = app / "Contents/MacOS"
    assert {f.name for f in macos.iterdir()} == {name, name.lower() + "-mcp"}
    with (app / "Contents/Info.plist").open("rb") as info:
        assert plistlib.load(info)["LSMinimumSystemVersion"] == "14.0"
subprocess.run([sys.executable, str(pathlib.Path(__file__).with_name("check-package.py")), str(root)], check=True)
