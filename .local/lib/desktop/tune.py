"""A theme made soothing and readable before it's rendered: its colours softened and a little warmer,
its syntax colours folded to a calm few, and every colour moved in lightness (its hue kept) until it
reads on the page: text 7:1, muted text and code 4.5:1, comments, punctuation and dim text 3.5:1.

Standard library only. Colours change lightness in OKLab, where that keeps hue and saturation.
"""

import copy
import math

# the default tuning ("soothing"); a theme's [style] may set softness, warmth and highlight
SOFTNESS = 0.75  # chroma kept: 1 the theme's own, lower more pastel
WARMTH = 0.20  # greys nudged towards amber: 0 none
HIGHLIGHT = "calm"  # full: every role its colour; calm: types as functions, constants as strings
WARM_HUE = math.radians(75)

NEUTRAL_UI = ("bg", "bg_alt", "surface", "overlay", "border", "selection")
# calm folds these roles into the one on the right
CALM = {"type": "function", "type_builtin": "function", "builtin": "function", "constant": "string",
        "number": "string", "boolean": "string", "parameter": "variable", "member": "variable", "escape": "operator"}


def _hx(h):
    return [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]


def _lin(v):
    return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4


def _gam(v):
    return 12.92 * v if v <= 0.0031308 else 1.055 * v ** (1 / 2.4) - 0.055


def oklab(h):
    r, g, b = map(_lin, _hx(h))
    l, m, s = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b,
               0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b,
               0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
    l, m, s = (math.copysign(abs(x) ** (1 / 3), x) for x in (l, m, s))
    return [0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s]


def from_oklab(L, a, b):
    l, m, s = (L + 0.3963377774 * a + 0.2158037573 * b, L - 0.1055613458 * a - 0.0638541728 * b,
               L - 0.0894841775 * a - 1.2914855480 * b)
    l, m, s = l ** 3, m ** 3, s ** 3
    rgb = (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
           -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
           -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)
    return "#" + "".join(f"{round(max(0, min(1, _gam(max(0, v)))) * 255):02x}" for v in rgb)


def luminance(h):
    r, g, b = map(_lin, _hx(h))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def readable(c, bg, target):
    """c with its lightness moved (hue and chroma kept) until it reads at target:1 on bg."""
    if contrast(c, bg) >= target:
        return c
    L, a, b = oklab(c)
    darker = contrast("#000000", bg) > contrast("#ffffff", bg)  # a light page wants darker ink
    for _ in range(100):
        L = max(0.0, min(1.0, L + (-0.01 if darker else 0.01)))
        c = from_oklab(L, a, b)
        if contrast(c, bg) >= target:
            break
    return c


def soften(c, s):
    L, a, b = oklab(c)
    return from_oklab(L, a * s, b * s)


def warm(c, w, k=0.018):
    L, a, b = oklab(c)
    return from_oklab(L, a + math.cos(WARM_HUE) * k * w, b + math.sin(WARM_HUE) * k * w)


def tune_mode(m, light, softness, warmth, highlight):
    """One mode's ui, ansi and syntax, tuned (a new dict)."""
    ui, ansi = dict(m["ui"]), dict(m["ansi"])
    for key in NEUTRAL_UI:  # the greys a little warmer
        ui[key] = warm(ui[key], warmth, 0.012 if key == "bg" and light else 0.01)
    bg = ui["bg"]
    ui["fg"] = readable(warm(ui["fg"], warmth, 0.01), bg, 7.0)
    ui["fg_muted"] = readable(warm(ui["fg_muted"], warmth, 0.014), bg, 4.6)
    if contrast(ui["on_primary"], ui["primary"]) < 4.5:  # the pill's text: whichever reads best on it
        ui["on_primary"] = max(("#111111", "#ffffff", ui["fg"], bg), key=lambda c: contrast(c, ui["primary"]))
    for key, c in ansi.items():
        if key == "c0" or (light and key in ("c7", "c15")):
            continue  # black, and white on a light page, aren't for reading
        ansi[key] = readable(warm(soften(c, softness), warmth * 0.3), bg, 3.5 if key == "c8" else 4.6)
    # syntax: the theme's own (official) colours, folded, softened, readable; text-like roles plain
    raw = dict(m.get("syntax", {}))
    italic = set(raw.pop("italic", []))
    roles = {k: (v, k in italic) for k, v in raw.items()}
    roles["variable"] = (ui["fg"], False)
    roles["punctuation"] = (ui["fg_muted"], False)
    roles.setdefault("comment", (ui["fg_muted"], True))
    for key, fallback in (("keyword", ui["secondary"]), ("function", ui["primary"]), ("string", ui["success"]),
                          ("constant", ui["accent"]), ("operator", ui["fg_muted"])):
        roles.setdefault(key, (fallback, False))
    if highlight == "calm":
        for key, to in CALM.items():
            roles[key] = (roles[to][0], roles.get(key, (None, False))[1] and roles[to][1])
    syntax = {}
    for key, (c, it) in roles.items():
        if key in ("variable", "punctuation"):
            out = c
        else:
            out = readable(warm(soften(c, softness), warmth * 0.3), bg, 3.6 if key == "comment" else 4.6)
        syntax[key] = {"fg": out, "italic": it}
    for key, to in (CALM.items() if highlight == "calm" else []):  # folded roles share exactly
        syntax[key] = dict(syntax[to])
    return {"ui": ui, "ansi": ansi, "syntax": syntax}


def tune(theme, modes):
    """The theme with every mode tuned; its [style] may set softness, warmth and highlight."""
    st = theme.get("style", {})
    softness, warmth, highlight = st.get("softness", SOFTNESS), st.get("warmth", WARMTH), st.get("highlight", HIGHLIGHT)
    out = copy.deepcopy(theme)
    for mode in modes:
        out[mode] = tune_mode(theme[mode], mode == "light", softness, warmth, highlight)
    return out
