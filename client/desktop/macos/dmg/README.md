# Installer window layout

`layout.DS_Store` is how Finder shows the macOS installer image: Sesori on the
left, Applications on the right. `.github/scripts/package_desktop_macos.py`
copies it into the image as `.DS_Store`. It is committed, so CI needs no Finder
and no extra package.

It places items by name, so `Sesori.app` and `Applications` must keep theirs.
It has no background picture, so it does not depend on the volume's name, and
Finder's own light or dark background shows.

To change it, edit the values below and run this from the repository root:

```bash
python3 -m venv /tmp/dmg-layout && /tmp/dmg-layout/bin/pip install ds_store==1.3.4
/tmp/dmg-layout/bin/python - <<'PY'
from ds_store import DSStore

with DSStore.open("client/desktop/macos/dmg/layout.DS_Store", "w+") as store:
    # The window: {{left, bottom}, {width, height}}, title bar included, with no bars or sidebar.
    store["."]["bwsp"] = {
        "WindowBounds": "{{200, 400}, {500, 280}}",
        "ShowToolbar": False, "ShowTabView": False, "ShowStatusBar": False, "ShowPathbar": False,
        "ShowSidebar": False, "ContainerShowSidebar": False, "PreviewPaneVisibility": False, "SidebarWidth": 180,
    }
    # Always icons, whatever view the user prefers. Background type 0 is Finder's own, which follows dark mode.
    store["."]["icvl"] = ("type", b"icnv")
    store["."]["icvp"] = {
        "viewOptionsVersion": 1, "arrangeBy": "none", "iconSize": 128.0, "textSize": 13.0,
        "labelOnBottom": True, "showIconPreview": True, "showItemInfo": False,
        "gridSpacing": 100.0, "gridOffsetX": 0.0, "gridOffsetY": 0.0,
        "scrollPositionX": 0.0, "scrollPositionY": 0.0, "backgroundType": 0,
        "backgroundColorRed": 1.0, "backgroundColorGreen": 1.0, "backgroundColorBlue": 1.0,
    }
    store["."]["vSrn"] = ("long", 1)
    # The middle of each icon, from the top left of the window's content.
    store["Sesori.app"]["Iloc"] = (130, 120)
    store["Applications"]["Iloc"] = (370, 120)
PY
```

Then open an image built with it on a Mac, in light and dark mode.
