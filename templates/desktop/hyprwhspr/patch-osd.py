"""Patch hyprwhspr's mic_osd for top-of-screen Superwhisper-style presentation."""

from pathlib import Path
import sys


def replace_once(path: Path, old: str, new: str) -> None:
    text = path.read_text(encoding="utf-8")
    count = text.count(old)
    if count != 1:
        raise RuntimeError(f"Expected 1 occurrence in {path}, found {count}:\n{old}")
    path.write_text(text.replace(old, new, 1), encoding="utf-8")


def main() -> None:
    mic_osd_dir = Path(sys.argv[1])

    # 1. Anchor layer-shell overlay to top-center and make surface click-through.
    window_py = mic_osd_dir / "window.py"
    replace_once(
        window_py,
        "import gi\n",
        "import cairo\nimport gi\n",
    )
    replace_once(
        window_py,
        """        # Anchor to bottom only (centers horizontally)
        Gtk4LayerShell.set_anchor(self, Gtk4LayerShell.Edge.BOTTOM, True)
        Gtk4LayerShell.set_anchor(self, Gtk4LayerShell.Edge.LEFT, False)
        Gtk4LayerShell.set_anchor(self, Gtk4LayerShell.Edge.RIGHT, False)
        Gtk4LayerShell.set_anchor(self, Gtk4LayerShell.Edge.TOP, False)
        
        # Margin from bottom
        Gtk4LayerShell.set_margin(self, Gtk4LayerShell.Edge.BOTTOM, 130)""",
        """        # Anchor to top only (centers horizontally)
        Gtk4LayerShell.set_anchor(self, Gtk4LayerShell.Edge.BOTTOM, False)
        Gtk4LayerShell.set_anchor(self, Gtk4LayerShell.Edge.LEFT, False)
        Gtk4LayerShell.set_anchor(self, Gtk4LayerShell.Edge.RIGHT, False)
        Gtk4LayerShell.set_anchor(self, Gtk4LayerShell.Edge.TOP, True)

        # Margin from top
        Gtk4LayerShell.set_margin(self, Gtk4LayerShell.Edge.TOP, 10)""",
    )
    replace_once(
        window_py,
        """        self.remove_css_class('background')
        self.add_css_class('mic-osd-window')""",
        """        self.remove_css_class('background')
        self.add_css_class('mic-osd-window')
        self.connect('map', self._on_map)

    def _on_map(self, *_args):
        surface = self.get_surface()
        if surface is not None:
            try:
                surface.set_input_region(cairo.Region())
            except Exception:
                pass""",
    )

    # 2. Trigger visualization on_show() hook and keep animations ticking even if audio monitor is absent.
    main_py = mic_osd_dir / "main.py"
    replace_once(
        main_py,
        """        self.visible = True
        if self.theme_watcher:
            self.theme_watcher.resume()
        self.window.set_visible(True)""",
        """        self.visible = True
        if self.theme_watcher:
            self.theme_watcher.resume()
        if hasattr(self.visualization, 'on_show'):
            self.visualization.on_show()
        self.window.set_visible(True)""",
    )
    replace_once(
        main_py,
        """    def _update(self):
        \"\"\"Update visualization with current audio data.\"\"\"
        if self.audio_monitor and self.window and self.visible:
            level = self.audio_monitor.get_level()
            samples = self.audio_monitor.get_samples()
            self.window.update(level, samples)
        return True  # Continue timer""",
        """    def _update(self):
        \"\"\"Update visualization with current audio data.\"\"\"
        if self.window and self.visible:
            if self.audio_monitor:
                level = self.audio_monitor.get_level()
                samples = self.audio_monitor.get_samples()
            else:
                level = 0.0
                samples = None
            self.window.update(level, samples)
        return True  # Continue timer""",
    )

    # 3. Render pill transcript preview below the capsule when preview_below is set.
    render_py = mic_osd_dir / "render.py"
    replace_once(
        render_py,
        """        pill_geometry = getattr(self.visualization, '_pill_geometry', None)
        if callable(pill_geometry):
            _, pill_y, _, _ = pill_geometry(width, height)
        else:
            pill_y = height - 46.0
        baseline = pill_y - config.offset_y""",
        """        pill_geometry = getattr(self.visualization, '_pill_geometry', None)
        if callable(pill_geometry):
            _, pill_y, _, pill_h = pill_geometry(width, height)
        else:
            pill_y, pill_h = height - 46.0, 42.0
        if getattr(self.visualization, 'preview_below', False):
            baseline = pill_y + pill_h + config.offset_y + effective_font_size
        else:
            baseline = pill_y - config.offset_y""",
    )


if __name__ == "__main__":
    main()
