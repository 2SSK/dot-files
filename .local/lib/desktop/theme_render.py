#!/usr/bin/env python3
"""Render a theme family/mode into ~/.local/state/desktop/theme (PRD §6.5).

usage: theme_render.py render <family> <dark|light>
       theme_render.py lint [family...]
       theme_render.py palettes

Standard library only. Every file under templates/ is a target, rendered to the same relative path.
A theme is rendered into a fresh directory next to the state path, which is a symlink swapped to it
in one step: readers see the old theme or the new one, never a mix.
"""

import fcntl
import hashlib
import json
import os
import shutil
import sys
import tempfile
import tomllib
from pathlib import Path
from string import Template

sys.path.insert(0, str(Path(__file__).resolve().parent))
import tune  # noqa: E402  (soothing and readable colours, tune.py beside this file)

SHARE = Path(__file__).resolve().parents[2] / "share/desktop"
THEMES = SHARE / "themes"
TEMPLATES = SHARE / "templates"
FONTS = SHARE / "fonts.toml"  # the font collections; shell.json's fonts.collection picks one
DEFAULT_FONTS = "inter"
MODES = ("dark", "light")
ROLES = ("bg", "bg_alt", "surface", "overlay", "fg", "fg_muted", "primary", "on_primary", "secondary",
         "accent", "success", "warning", "error", "border", "border_active", "selection")
ANSI = tuple(f"c{i}" for i in range(16))
# a theme's [style]: the shape of the shell, sway and kitty. Colours may name a ui role ("surface")
# or be hex; fonts left out come from the font collection.
STYLE = {"bar": "bg", "pill": "primary", "on_pill": "on_primary", "bar_weight": 800, "font_scale": 1.0,
         "radii": [8, 5, 2], "frame_width": 12, "panel_radius": 18, "border_width": 2, "window_radius": 12,
         "gap_inner": 16, "gap_outer": 0,  # 16 everywhere: between windows, and to the frame
         "shadow": "soft", "crt": False}
SHADOWS = {  # SwayFX's shadow settings by kind
    "soft": "shadows enable\nshadow_blur_radius 22\nshadow_offset 0 6\nshadow_color #00000047\n"
            "shadow_inactive_color #0000001f",  # a soft lift that stays inside the gap, lighter out of focus
    "hard": "shadows enable\nshadow_blur_radius 1\nshadow_offset 4 4\nshadow_color #000000ff\n"
            "shadow_inactive_color #000000aa",
    "none": "shadows disable",
}


class ThemeError(Exception):
    pass


def targets():
    """Every template, as a path relative to templates/ (also its output path)."""
    return sorted(str(p.relative_to(TEMPLATES)) for p in TEMPLATES.rglob("*") if p.is_file())


def files():
    """Every family's file by name."""
    return {p.stem: p for p in sorted(THEMES.glob("*.toml"))}


def path_of(family):
    path = files().get(family)
    if path is None:
        raise ThemeError(f"unknown theme '{family}' (known: {', '.join(files())})")
    return path


def load(family):
    with path_of(family).open("rb") as f:
        return tomllib.load(f)


def palettes():
    """Every family's name and its dark and light ui colours (the shell's theme picker)."""
    themes = []
    for family in files():
        theme = load(family)
        themes.append({"family": family, "name": theme["meta"]["name"],
                       **{mode: theme[mode]["ui"] for mode in ("dark", "light") if mode in theme}})
    return themes


def contrast(a, b):
    """WCAG 2 contrast ratio of two #rrggbb colours."""
    def luminance(hex_colour):
        channels = [int(hex_colour[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        r, g, b = (c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    hi, lo = sorted((luminance(a), luminance(b)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def modes_of(theme):
    """The modes a theme has: both, or one (ink is light only, retro dark only)."""
    return [m for m in MODES if m in theme]


def style(theme, mode):
    """The theme's style for this mode: defaults, then its [style]; role names resolved to colours."""
    ui = theme[mode]["ui"]
    st = {**STYLE, **theme.get("style", {})}
    for key in ("bar", "pill", "on_pill"):
        st[key] = ui.get(st[key], st[key])
    # the frame's inner corner runs parallel to the windows' inside it: their corner plus the gap
    st.setdefault("frame_radius", st["window_radius"] + st["gap_inner"] + st["gap_outer"])
    return st


def lint(theme):
    """Problems with a loaded theme: missing keys, or text contrast below WCAG AA."""
    problems = [] if modes_of(theme) else ["no mode: a theme needs [dark.*] or [light.*]"]
    if (shadow := theme.get("style", {}).get("shadow", "soft")) not in SHADOWS:
        problems.append(f"style.shadow '{shadow}' (soft, hard or none)")
    for mode in modes_of(theme):
        for table, keys in (("ui", ROLES), ("ansi", ANSI)):
            missing = [k for k in keys if k not in theme.get(mode, {}).get(table, {})]
            if missing:
                problems.append(f"{mode}.{table} missing {', '.join(missing)}")
        if problems:
            continue
        ui = theme[mode]["ui"]
        for role, minimum in (("fg", 4.5), ("fg_muted", 3.0)):
            ratio = contrast(ui[role], ui["bg"])
            if ratio < minimum:
                problems.append(f"{mode} {role}/bg contrast {ratio:.2f} < {minimum}")
    return problems


def collections():
    with FONTS.open("rb") as f:
        return {k: v for k, v in tomllib.load(f).items() if k not in ("scale", "pixel")}


def scales():
    """How much larger a font drawn small is set (fonts.toml's [scale]); 1 for the rest."""
    with FONTS.open("rb") as f:
        return tomllib.load(f).get("scale", {})


def pixel_fonts():
    """Pixel fonts and their crisp code size (fonts.toml's [pixel])."""
    with FONTS.open("rb") as f:
        return tomllib.load(f).get("pixel", {})


def fonts(theme=None):
    """The chosen collection (shell.json's fonts.collection, else inter): its name and fonts; a
    theme's own fonts ([style] font_ui, font_display, font_mono) in place of the collection's."""
    config = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "desktop/shell.json"
    try:
        settings = json.loads(config.read_text())
        chosen = settings.get("fonts", {}).get("collection") or DEFAULT_FONTS
    except (OSError, ValueError, AttributeError):
        settings, chosen = {}, DEFAULT_FONTS
    known = collections()
    if chosen not in known:
        chosen = DEFAULT_FONTS
    c = dict(known[chosen])
    # shell.json's own picks (desktop font ui|mono) over the collection's; the interface font heads too
    picked = settings.get("fonts", {}) if isinstance(settings, dict) else {}
    if picked.get("ui"):
        c["ui"] = c["display"] = picked["ui"]
    if picked.get("mono"):
        c["mono"] = picked["mono"]
    own = (theme or {}).get("style", {})  # a theme's own fonts (retro, ubuntu) over both
    out = {"collection": chosen, **{r: own.get(f"font_{r}", c[r]) for r in ("ui", "display", "mono")}}
    sc = scales()
    out["ui_scale"], out["mono_scale"] = sc.get(out["ui"], 1.0), sc.get(out["mono"], 1.0)
    return out


def variables(theme, family, mode, state):
    dark = mode == "dark"
    values = {
        "family": family, "mode": mode,
        "state": str(state),  # absolute: qt5ct/qt6ct can't resolve ~ or relative paths
        "gtk_theme": "adw-gtk3-dark" if dark else "adw-gtk3",
        "color_scheme": "prefer-dark" if dark else "prefer-light",
        "icon_theme": f"Tela-circle-blue-{mode}",
        # terminals see-through in dark mode; opaque in light, where a wallpaper behind greys it out
        "terminal_opacity": "0.9" if dark else "1.0",
        **{f"font_{role}": name for role, name in fonts(theme).items() if not role.endswith("_scale")},
    }
    f = fonts(theme)
    half = lambda x: f"{round(x * 2) / 2:g}"  # sizes to the half point: 15.5, 14
    pixel = pixel_fonts()
    values.update({
        # a pixel font at its exact crisp size, not rounded
        "mono_size": f"{pixel[f['mono']]:g}" if pixel.get(f["mono"]) else half(14 * f["mono_scale"]),
        "ui_size": half(11 * f["ui_scale"]),
        "pixel_font_rules": "".join(
            f'  <match target="font">\n    <test name="family"><string>{name}</string></test>\n'
            '    <edit name="hinting" mode="assign"><bool>false</bool></edit>\n  </match>\n' for name in pixel),
    })
    st = style(theme, mode)
    values.update({"border_width": st["border_width"], "window_radius": st["window_radius"],
                   "gap_inner": st["gap_inner"], "gap_outer": st["gap_outer"], "shadows": SHADOWS[st["shadow"]]})
    for role, v in theme[mode].get("syntax", {}).items():
        values[f"syn_{role}"] = v["fg"]
        values[f"syn_{role}_style"] = "italic" if v["italic"] else ""
    for m in MODES:
        own = m if m in theme else mode  # a one-mode theme fills the other mode's names with its own
        for key, colour in {**theme[own]["ui"], **theme[own]["ansi"]}.items():
            values[f"{m}_{key}"] = colour
            values[f"{m}_{key}_x"] = colour.lstrip("#")  # foot wants bare hex
            if m == mode:
                values[key] = colour
                values[f"{key}_x"] = colour.lstrip("#")
                # 0-1 numbers, as shaders take colours: "0.537, 0.706, 0.980"
                values[f"{key}_f"] = ", ".join(f"{int(colour[i:i + 2], 16) / 255:.3f}" for i in (1, 3, 5))
    return values


def fingerprint(family, mode, state):
    """Everything a render depends on; an unchanged fingerprint means an identical render."""
    h = hashlib.sha256(f"{family}\0{mode}\0{state}\0".encode())
    h.update(Path(__file__).read_bytes())  # the renderer itself
    h.update(path_of(family).read_bytes())
    h.update(json.dumps(fonts(load(family)), sort_keys=True).encode())  # another collection, another render
    for target in targets():
        h.update(f"\0{target}\0".encode())
        h.update((TEMPLATES / target).read_bytes())
    return h.hexdigest()


def render(family, mode, state):
    """Render into a new directory beside state, then point state (a symlink) at it. A request
    identical to the current render (same fingerprint) leaves it in place."""
    if mode not in MODES:
        raise ThemeError(f"unknown mode '{mode}' (dark or light)")
    theme = load(family)
    if problems := lint(theme):
        raise ThemeError(f"{family}: " + "; ".join(problems))
    if mode not in theme:  # a one-mode theme: its mode, whichever was asked for
        mode = modes_of(theme)[0]
    theme = tune.tune(theme, modes_of(theme))  # soothing and readable, every mode

    state = Path(state)
    state.parent.mkdir(parents=True, exist_ok=True)
    with open(state.parent / f".{state.name}.lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)  # one render at a time
        digest = fingerprint(family, mode, state)
        if state.is_symlink() and (state / ".fingerprint").is_file() \
                and (state / ".fingerprint").read_text() == digest:
            return
        new = Path(tempfile.mkdtemp(dir=state.parent, prefix=f".{state.name}."))
        new.chmod(0o755)  # mkdtemp makes it private
        values = variables(theme, family, mode, state)
        for target in targets():
            out = new / target
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_text(Template((TEMPLATES / target).read_text()).substitute(values))
        palette = {"meta": theme["meta"], "mode": mode, "ui": theme[mode]["ui"], "ansi": theme[mode]["ansi"],
                   "syntax": theme[mode]["syntax"],
                   # every collection too: the shell switches font the moment shell.json changes
                   "style": style(theme, mode),
                   "fonts": {**fonts(theme), "own": any(k.startswith("font_") for k in theme.get("style", {})),
                             "all": {name: {r: c[r] for r in ("ui", "display", "mono")}
                                     for name, c in collections().items()}}}
        (new / "palette.json").write_text(json.dumps(palette, indent=2) + "\n")
        (new / "current").write_text(f"family={family}\nmode={mode}\n")
        (new / ".fingerprint").write_text(digest)

        if state.exists() and not state.is_symlink():  # a plain directory from before; the renderer owns it
            shutil.rmtree(state)
        link = state.parent / f".{state.name}.link"
        link.unlink(missing_ok=True)
        link.symlink_to(new.name)
        os.replace(link, state)  # the switch, atomic
        for old in state.parent.glob(f".{state.name}.*"):  # earlier renders, and leftovers of failed ones
            if old.is_dir() and not old.is_symlink() and old != new:
                shutil.rmtree(old)


def state_dir():
    base = os.environ.get("XDG_STATE_HOME") or Path.home() / ".local/state"
    return Path(base) / "desktop/theme"


def main(argv):
    try:
        if argv[:1] == ["render"] and len(argv) == 3:
            render(argv[1], argv[2], state_dir())
            return 0
        if argv == ["palettes"]:
            print(json.dumps(palettes()))
            return 0
        if argv[:1] == ["lint"]:
            families = argv[1:] or list(files())
            failed = False
            for family in families:
                for problem in lint(load(family)):
                    print(f"{family}: {problem}", file=sys.stderr)
                    failed = True
            return 1 if failed else 0
    except ThemeError as e:
        print(f"error: {e}", file=sys.stderr)
        return 1
    print(__doc__.split("\n\n")[1], file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
