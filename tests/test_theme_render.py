"""theme_render.py: palette lint, rendering, the atomic switch, and golden output.

Goldens hold one variant (tokyonight dark) of every template; every other variant must render too.
Run: python3 -m unittest discover -s tests
Refresh goldens after an intended change: UPDATE_GOLDEN=1 python3 -m unittest discover -s tests
"""

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(REPO / ".local/lib/desktop"))
import theme_render as tr  # noqa: E402

# no shell.json of the machine's: the default font collection, whatever this laptop has chosen
os.environ["XDG_CONFIG_HOME"] = tempfile.mkdtemp(prefix="theme-render-config.")
GOLDEN = REPO / "tests/golden/theme/tokyonight-dark"
FAMILIES = sorted(p.stem for p in tr.THEMES.glob("*.toml"))


class Contrast(unittest.TestCase):
    def test_black_on_white_is_21(self):
        self.assertAlmostEqual(tr.contrast("#000000", "#ffffff"), 21.0, places=2)

    def test_same_colour_is_1(self):
        self.assertAlmostEqual(tr.contrast("#7aa2f7", "#7aa2f7"), 1.0)


class Lint(unittest.TestCase):
    def test_shipped_themes_pass(self):
        self.assertEqual(FAMILIES, ["catppuccin", "gruvbox", "ink", "kanagawa", "rosepine", "tokyonight", "ubuntu"])
        for family in FAMILIES:
            with self.subTest(family=family):
                self.assertEqual(tr.lint(tr.load(family)), [])

    def test_low_contrast_is_reported(self):
        theme = tr.load("tokyonight")
        theme["dark"]["ui"]["fg_muted"] = theme["dark"]["ui"]["bg"]
        problems = tr.lint(theme)
        self.assertEqual(len(problems), 1)
        self.assertIn("dark fg_muted", problems[0])

    def test_missing_role_is_reported(self):
        theme = tr.load("tokyonight")
        del theme["light"]["ui"]["accent"]
        self.assertTrue(any("light.ui missing accent" in p for p in tr.lint(theme)))


class Modes(unittest.TestCase):
    """A theme may have one mode only (ink is light, retro and ubuntu dark); the other falls back to it."""

    def setUp(self):
        self.state = Path(tempfile.mkdtemp()) / "theme"

    def test_a_single_mode_theme_lints(self):
        theme = tr.load("tokyonight")
        del theme["light"]
        self.assertEqual(tr.lint(theme), [])

    def test_a_theme_with_no_mode_is_reported(self):
        theme = tr.load("tokyonight")
        del theme["light"], theme["dark"]
        self.assertTrue(tr.lint(theme))

    def test_the_missing_mode_falls_back_to_the_one_there(self):
        tr.render("ink", "dark", self.state)
        self.assertEqual((self.state / "current").read_text(), "family=ink\nmode=light\n")
        self.assertEqual(json.loads((self.state / "palette.json").read_text())["mode"], "light")


class Style(unittest.TestCase):
    """palette.json's style: the shape of the shell, sway and kitty per theme, with defaults."""

    def setUp(self):
        self.state = Path(tempfile.mkdtemp()) / "theme"

    def palette(self, family, mode):
        tr.render(family, mode, self.state)
        return json.loads((self.state / "palette.json").read_text())

    def test_defaults(self):
        p = self.palette("tokyonight", "dark")
        st, ui = p["style"], p["ui"]
        self.assertEqual(st["radii"], [8, 5, 2])
        self.assertEqual((st["frame_width"], st["panel_radius"], st["gap_inner"], st["gap_outer"]), (12, 18, 12, 6))
        self.assertEqual((st["pill"], st["on_pill"], st["bar"]), (ui["primary"], ui["on_primary"], ui["bg"]))
        self.assertEqual((st["border_width"], st["window_radius"], st["shadow"], st["crt"]), (2, 10, "soft", False))

    def test_roles_resolve_to_colours(self):
        p = self.palette("ink", "light")
        self.assertEqual(p["style"]["bar"], p["ui"]["surface"])
        self.assertEqual(p["style"]["pill"], p["ui"]["fg"])

    def test_a_theme_s_fonts_win_over_the_collection(self):
        p = self.palette("ubuntu", "dark")
        self.assertEqual(p["fonts"]["mono"], "UbuntuMono Nerd Font")
        self.assertFalse(p["style"]["crt"])
        self.assertIn("font_family UbuntuMono Nerd Font", (self.state / "kitty.conf").read_text())

    def test_shell_json_fonts_win_over_the_collection_not_over_the_theme(self):
        config = Path(os.environ["XDG_CONFIG_HOME"]) / "desktop"
        config.mkdir(parents=True, exist_ok=True)
        (config / "shell.json").write_text(json.dumps({"fonts": {"ui": "IBM Plex Sans", "mono": "IBM Plex Mono"}}))
        try:
            f = self.palette("tokyonight", "dark")["fonts"]
            self.assertEqual((f["ui"], f["display"], f["mono"]), ("IBM Plex Sans", "IBM Plex Sans", "IBM Plex Mono"))
            self.assertEqual(self.palette("ubuntu", "dark")["fonts"]["mono"], "UbuntuMono Nerd Font")
        finally:
            (config / "shell.json").unlink()

    def test_kitty_s_cursor_streaks_with_motion_blur_in_every_theme_retro_too(self):
        self.palette("gruvbox", "dark")
        state = self.state
        self.assertIn(f"custom_shaders {state}/kitty-cursor.pipeline", (state / "kitty.conf").read_text())
        for name in ("kitty-cursor.pipeline", "kitty-retro.pipeline"):
            text = (state / name).read_text()
            self.assertIn("shaders cursor-trail-motion-blur", text, name)
            self.assertNotIn("cursor-trail-particles", text, name)
        self.assertIn("var float WARP = 0.18", (state / "kitty-retro.pipeline").read_text())  # retro as it is

    def test_the_frame_s_corner_runs_parallel_to_the_windows(self):
        # the frame's inner corner = a window's corner + the gap between them, so the curves are concentric
        for family in ("tokyonight", "ink", "ubuntu"):
            st = self.palette(family, tr.modes_of(tr.load(family))[0])["style"]
            self.assertEqual(st["frame_radius"], st["window_radius"] + st["gap_inner"] + st["gap_outer"], family)
        conf = (self.state / "sway-style.conf").read_text()
        self.assertIn("gaps inner 12", conf)
        self.assertIn("gaps outer 6", conf)

    def test_sway_follows_the_style(self):
        tr.render("ubuntu", "dark", self.state)
        conf = (self.state / "sway-style.conf").read_text()
        self.assertIn("default_border pixel 2", conf)
        self.assertIn("corner_radius 12", conf)
        self.assertIn("shadows enable", conf)


class Render(unittest.TestCase):
    def setUp(self):
        self.state = Path(tempfile.mkdtemp()) / "theme"

    def test_writes_state_files(self):
        tr.render("catppuccin", "light", self.state)
        self.assertEqual((self.state / "current").read_text(), "family=catppuccin\nmode=light\n")
        palette = json.loads((self.state / "palette.json").read_text())
        self.assertEqual(palette["meta"]["family"], "catppuccin")
        self.assertEqual(palette["mode"], "light")
        self.assertEqual(palette["ui"]["bg"], "#eff1f5")
        self.assertEqual(len(palette["ansi"]), 16)
        # every template (top-level name), the palette and the marker; nothing else
        expected = {t.split("/")[0] for t in tr.targets()} | {"palette.json", "current", ".fingerprint"}
        self.assertEqual(sorted(p.name for p in self.state.iterdir()), sorted(expected))

    def test_templates_dir_is_the_target_list(self):
        self.assertIn("kitty.conf", tr.targets())
        self.assertIn("pspg/.pspg_theme_desktop", tr.targets())  # hidden and nested files count too
        self.assertEqual(len(tr.targets()), sum(1 for p in tr.TEMPLATES.rglob("*") if p.is_file()))

    def test_switch_is_one_symlink_swap_and_old_renders_go(self):
        tr.render("tokyonight", "dark", self.state)
        first = self.state.resolve()
        (self.state / "btop.theme").write_text("stale")  # an output no template makes any more
        tr.render("gruvbox", "light", self.state)
        self.assertTrue(self.state.is_symlink())
        self.assertNotEqual(self.state.resolve(), first)
        self.assertFalse(first.exists())
        self.assertFalse((self.state / "btop.theme").exists())
        siblings = [p.name for p in self.state.parent.iterdir() if p.is_dir() and not p.is_symlink()]
        self.assertEqual(siblings, [self.state.resolve().name])  # only the live render remains

    def test_an_unchanged_request_keeps_the_current_render(self):
        tr.render("catppuccin", "dark", self.state)
        live = self.state.resolve()
        tr.render("catppuccin", "dark", self.state)
        self.assertEqual(self.state.resolve(), live)  # nothing re-rendered
        tr.render("catppuccin", "light", self.state)
        self.assertNotEqual(self.state.resolve(), live)

    def test_a_plain_state_directory_from_before_is_replaced(self):
        self.state.mkdir(parents=True)
        (self.state / "kitty.conf").write_text("old")
        tr.render("tokyonight", "dark", self.state)
        self.assertTrue(self.state.is_symlink())
        self.assertNotEqual((self.state / "kitty.conf").read_text(), "old")


    def test_silicon_gets_a_code_theme_from_the_palette(self):
        tr.render("gruvbox", "dark", self.state)
        theme = (self.state / "silicon.tmTheme").read_text()
        self.assertIn("<string>#282828</string>", theme)  # gruvbox dark bg
        self.assertIn("<string>comment</string>", theme)


    def test_opencode_gets_a_transparent_theme(self):
        tr.render("gruvbox", "dark", self.state)
        theme = json.loads((self.state / "opencode/themes/desktop.json").read_text())
        self.assertEqual(theme["theme"]["background"], "none")
        self.assertEqual(theme["theme"]["text"], "#ebdbb2")

    def test_unknown_family_or_mode(self):
        with self.assertRaises(tr.ThemeError):
            tr.render("nope", "dark", self.state)
        with self.assertRaises(tr.ThemeError):
            tr.render("tokyonight", "dim", self.state)

    def test_terminals_opaque_in_light_mode(self):
        """See-through in dark mode; opaque in light, where a wallpaper behind would grey it out."""
        tr.render("catppuccin", "dark", self.state)
        self.assertIn("background_opacity 0.9\n", (self.state / "kitty.conf").read_text())
        tr.render("catppuccin", "light", self.state)
        self.assertIn("background_opacity 1.0\n", (self.state / "kitty.conf").read_text())

    def test_golden_output(self):
        tr.render("tokyonight", "dark", self.state)
        for name in tr.targets():
            with self.subTest(target=name):
                got = (self.state / name).read_text().replace(str(self.state), "<state>")
                golden = GOLDEN / name.replace("/", "-")
                if os.environ.get("UPDATE_GOLDEN"):
                    golden.parent.mkdir(parents=True, exist_ok=True)
                    golden.write_text(got)
                self.assertEqual(got, golden.read_text(), f"{golden} differs")
        stale = {p.name for p in GOLDEN.iterdir()} - {t.replace("/", "-") for t in tr.targets()}
        self.assertEqual(stale, set(), "goldens of templates that no longer exist")

    def test_every_variant_renders(self):
        for family in FAMILIES:
            for mode in tr.MODES:
                with self.subTest(family=family, mode=mode):
                    tr.render(family, mode, self.state)  # a missing placeholder raises KeyError
                    got = mode if mode in tr.load(family) else tr.modes_of(tr.load(family))[0]
                    self.assertEqual((self.state / "current").read_text(), f"family={family}\nmode={got}\n")


class Cli(unittest.TestCase):
    def run_cli(self, *args, **env):
        return subprocess.run([sys.executable, str(REPO / ".local/lib/desktop/theme_render.py"), *args],
                              capture_output=True, text=True, env={**os.environ, **env})

    def test_lint_exits_0(self):
        self.assertEqual(self.run_cli("lint").returncode, 0)

    def test_usage_exits_2(self):
        self.assertEqual(self.run_cli("bogus").returncode, 2)

    def test_render_to_xdg_state(self):
        state = tempfile.mkdtemp()
        result = self.run_cli("render", "gruvbox", "dark", XDG_STATE_HOME=state)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue((Path(state) / "desktop/theme/kitty.conf").is_file())
        self.assertTrue((Path(state) / "desktop/theme").is_symlink())


if __name__ == "__main__":
    unittest.main()
