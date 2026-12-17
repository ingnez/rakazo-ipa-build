"""Supply compatible icon declarations in the final unsigned device application."""
import json
import plistlib
from pathlib import Path
import subprocess
import sys


def bundle(project, app):
    plist = app / "Info.plist"
    info = plistlib.loads(plist.read_bytes())
    assets = project / "assets"
    if not (app / "Assets.car").is_file():
        raise ValueError("The compiled icon catalog is missing")
    sources = {"AppIcon": assets / "bot-icon.png"}
    for file in sorted((assets / "app-icons").glob("*.png")):
        if file.stem != "default":
            sources["AppIcon-" + file.stem] = file
    if len(sources) != 11:
        raise ValueError("Expected one primary icon and ten alternates")

    entries = []
    for name, source in sources.items():
        for suffix, size in [
            ("60x60", 60), ("60x60@2x", 120), ("60x60@3x", 180),
            ("76x76~ipad", 76), ("76x76@2x~ipad", 152), ("83.5x83.5@2x~ipad", 167),
        ]:
            entries.append(dict(source=str(source), file=str(app / (name + suffix + ".png")), size=size))

    for key in ("CFBundleIcons", "CFBundleIcons~ipad"):
        icons = info[key]
        names = [("AppIcon", icons["CFBundlePrimaryIcon"]), *icons["CFBundleAlternateIcons"].items()]
        if {name for name, _ in names} != set(sources):
            raise ValueError(f"{key} does not match the icon sources")
        for name, icon in names:
            if icon.get("CFBundleIconName") != name:
                raise ValueError(f"Unexpected catalog entry for {name}")
            files = [name + "60x60"]
            if key.endswith("~ipad"):
                files.extend([name + "76x76", name + "83.5x83.5"])
            icon["CFBundleIconFiles"] = list(dict.fromkeys(files + icon.get("CFBundleIconFiles", [])))
    info["CFBundleIconFiles"] = ["AppIcon60x60"]
    info["CFBundleIconFile"] = "AppIcon.png"
    entries.append(dict(source=str(sources["AppIcon"]), file=str(app / "AppIcon.png"), size=180))
    subprocess.run(["node", str(Path(__file__).with_name("render-icons.cjs").resolve())],
                   cwd=project, input=json.dumps(entries), text=True, check=True)
    plist.write_bytes(plistlib.dumps(info, fmt=plistlib.FMT_BINARY, sort_keys=False))


if __name__ == "__main__":
    bundle(*(Path(p).resolve() for p in sys.argv[1:]))
