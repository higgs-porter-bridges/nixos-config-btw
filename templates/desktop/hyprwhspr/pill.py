"""Superwhisper-inspired top-of-screen floating pill visualization for mic-osd."""

import math
import time

import cairo
import numpy as np

from .base import AutoGain, BaseVisualization, StateManager, VisualizerState
from ..theme import theme


class PillVisualization(BaseVisualization):
    """A sleek floating obsidian capsule with live waveform, state indicator, and timer."""

    show_preview = True
    preview_mode = "pill"
    preview_below = True

    PILL_WIDTH = 240
    PILL_HEIGHT = 44
    PILL_TOP_PADDING = 6.0
    # Surfaces this tall are reserving space for live transcript preview below the pill.
    PREVIEW_HEIGHT_THRESHOLD = PILL_HEIGHT + 34

    NUM_BARS = 23
    BAR_WIDTH = 3.0
    BAR_GAP = 3.0
    MIN_HEIGHT = 3.5
    MAX_HEIGHT = 26.0
    NOISE_GATE = 0.005
    INPUT_GAIN = 20.0

    ENTER_DURATION = 0.18
    EXIT_HOLD = 0.72
    EXIT_FADE = 0.30

    def __init__(self):
        super().__init__()
        self.num_bars = self.NUM_BARS
        self.bar_heights = np.zeros(self.num_bars, dtype=np.float64)
        self.state_manager = StateManager()
        self._last_update = time.monotonic()
        self.auto_gain = AutoGain(min_gain=self.INPUT_GAIN, noise_floor=0.002)

        now = time.monotonic()
        self._shown_at = now
        self._session_start = now
        self._elapsed_seconds = 0.0
        self._timer_running = True

        # Precompute smooth symmetrical bell-curve envelope (Superwhisper signature taper)
        positions = np.linspace(0.0, 1.0, self.num_bars)
        self._bar_positions = positions
        self._center_envelope = 0.42 + 0.58 * np.power(np.sin(math.pi * positions), 0.85)

    def on_show(self):
        """Reset entrance animation, bars, and session timer when overlay appears."""
        now = time.monotonic()
        self._shown_at = now
        self._session_start = now
        self._elapsed_seconds = 0.0
        self._timer_running = True
        self.bar_heights.fill(0.0)
        self.auto_gain.reset()

    @staticmethod
    def _rounded_rect(
        cr: cairo.Context,
        x: float,
        y: float,
        width: float,
        height: float,
        radius: float,
    ):
        radius = min(radius, width / 2.0, height / 2.0)
        cr.new_sub_path()
        cr.arc(x + width - radius, y + radius, radius, -math.pi / 2, 0)
        cr.arc(x + width - radius, y + height - radius, radius, 0, math.pi / 2)
        cr.arc(x + radius, y + height - radius, radius, math.pi / 2, math.pi)
        cr.arc(x + radius, y + radius, radius, math.pi, 3 * math.pi / 2)
        cr.close_path()

    @staticmethod
    def _resample(values: np.ndarray, count: int) -> np.ndarray:
        if values is None or len(values) == 0:
            return np.zeros(count, dtype=np.float64)
        values = np.abs(np.asarray(values, dtype=np.float64).reshape(-1))
        if len(values) == count:
            return values
        old_x = np.linspace(0.0, 1.0, len(values))
        new_x = np.linspace(0.0, 1.0, count)
        return np.interp(new_x, old_x, values)

    @staticmethod
    def _spatial_smooth(values: np.ndarray) -> np.ndarray:
        """Light 3-tap smoothing so neighboring bars flow organically."""
        if len(values) < 3:
            return values
        padded = np.pad(values, (1, 1), mode="edge")
        return 0.22 * padded[:-2] + 0.56 * padded[1:-1] + 0.22 * padded[2:]

    def set_state(self, state_str: str):
        new_state = (state_str or "recording").lower()
        prev_state = self.state_manager.current_state.value
        self.state_manager.set_state_from_string(new_state)

        now = time.monotonic()
        if new_state == "recording":
            if not self._timer_running:
                self._session_start = now
                self._timer_running = True
        elif new_state in ("paused", "processing", "success", "error"):
            if self._timer_running and prev_state == "recording":
                self._elapsed_seconds += max(0.0, now - self._session_start)
                self._timer_running = False

    def _get_elapsed_seconds(self) -> float:
        if self._timer_running:
            return self._elapsed_seconds + max(0.0, time.monotonic() - self._session_start)
        return self._elapsed_seconds

    @staticmethod
    def _format_elapsed(seconds: float) -> str:
        total = max(0, int(seconds))
        minutes = total // 60
        secs = total % 60
        return f"{minutes}:{secs:02d}"

    def _enter_progress(self) -> float:
        elapsed = max(0.0, time.monotonic() - self._shown_at)
        t = min(1.0, elapsed / self.ENTER_DURATION)
        # OutCubic easing
        return 1.0 - (1.0 - t) ** 3

    def _exit_progress(self) -> float:
        """Returns 1.0 normally, fading smoothly to 0.0 during SUCCESS teardown."""
        if self.state_manager.current_state != VisualizerState.SUCCESS:
            return 1.0
        elapsed = time.time() - self.state_manager.state_changed_at
        if elapsed <= self.EXIT_HOLD:
            return 1.0
        t = min(1.0, (elapsed - self.EXIT_HOLD) / self.EXIT_FADE)
        return max(0.0, 1.0 - t * t)

    def _pill_geometry(self, width: int, height: int):
        pill_w = min(float(self.PILL_WIDTH), float(width) - 16.0)
        pill_h = min(float(self.PILL_HEIGHT), float(height) - 12.0)
        x = (width - pill_w) / 2.0

        enter = self._enter_progress()
        exit_alpha = self._exit_progress()
        slide_in = (1.0 - enter) * -6.0
        slide_out = (1.0 - exit_alpha) * -4.0

        y = self.PILL_TOP_PADDING + slide_in + slide_out
        return x, y, pill_w, pill_h

    def update(self, level: float, samples: np.ndarray = None):
        super().update(level, samples)
        now = time.monotonic()
        dt = min(0.05, max(0.001, now - self._last_update))
        self._last_update = now

        self.state_manager.animation_phase = (
            self.state_manager.animation_phase + dt * 5.6
        ) % (2.0 * math.pi)

        state = self.state_manager.current_state
        positions = self._bar_positions

        if state == VisualizerState.RECORDING:
            audio = self._resample(samples, self.num_bars)
            from_samples = bool(np.any(audio))
            if not from_samples:
                audio[:] = max(0.0, float(level))

            if from_samples:
                gain = self.auto_gain.update(float(audio.max()))
                gate = self.auto_gain.gate(self.NOISE_GATE)
            else:
                gain, gate = self.INPUT_GAIN, self.NOISE_GATE

            gated = np.maximum(audio - gate, 0.0) * gain
            energy = np.power(np.clip(gated * 1.25, 0.0, 1.0), 0.60)
            energy = self._spatial_smooth(energy)
            target = np.clip(energy * self._center_envelope, 0.0, 1.0)

        elif state == VisualizerState.PROCESSING:
            phase = self.state_manager.animation_phase
            # Flowing double-harmonic shimmer wave
            wave1 = 0.5 + 0.5 * np.sin(phase * 1.15 - positions * 2.4 * math.pi)
            wave2 = 0.5 + 0.5 * np.sin(phase * 0.70 + positions * 1.5 * math.pi)
            target = (0.12 + 0.74 * (0.72 * wave1 + 0.28 * wave2)) * self._center_envelope

        elif state == VisualizerState.ERROR:
            pulse = 0.20 + 0.55 * abs(math.sin(self.state_manager.animation_phase * 2.2))
            target = np.full(self.num_bars, pulse) * self._center_envelope

        elif state == VisualizerState.PAUSED:
            target = np.zeros(self.num_bars)

        else:  # SUCCESS: calm settle
            target = np.zeros(self.num_bars)

        rise = 1.0 - math.exp(-dt * 20.0)
        fall = 1.0 - math.exp(-dt * 9.5)
        blend = np.where(target > self.bar_heights, rise, fall)
        self.bar_heights += (target - self.bar_heights) * blend

    def draw_background(self, cr: cairo.Context, width: int, height: int):
        x, y, pill_w, pill_h = self._pill_geometry(width, height)
        alpha = self._enter_progress() * self._exit_progress()
        if alpha <= 0.01:
            return

        radius = pill_h / 2.0

        # Smooth multi-pass drop shadow underneath capsule (no visible banding)
        shadow_steps = 10
        for step in range(shadow_steps, 0, -1):
            frac = step / shadow_steps
            expand = 0.5 + 4.5 * frac
            dy = 1.0 + 7.5 * frac
            shadow_a = 0.065 * ((1.0 - frac * 0.82) ** 1.6)
            self._rounded_rect(
                cr,
                x - expand,
                y + dy - expand * 0.35,
                pill_w + expand * 2.0,
                pill_h + expand * 1.1,
                radius + expand,
            )
            cr.set_source_rgba(0.0, 0.0, 0.0, shadow_a * alpha)
            cr.fill()

        # Deep obsidian capsule fill with subtle vertical depth gradient
        bg = theme.background
        bg_r = bg[0] if len(bg) >= 1 else 0.05
        bg_g = bg[1] if len(bg) >= 2 else 0.05
        bg_b = bg[2] if len(bg) >= 3 else 0.06
        bg_a = bg[3] if len(bg) >= 4 else 0.93

        top_r = min(1.0, bg_r + 0.045)
        top_g = min(1.0, bg_g + 0.045)
        top_b = min(1.0, bg_b + 0.050)

        fill_grad = cairo.LinearGradient(x, y, x, y + pill_h)
        fill_grad.add_color_stop_rgba(0.0, top_r, top_g, top_b, bg_a * alpha)
        fill_grad.add_color_stop_rgba(1.0, bg_r, bg_g, bg_b, min(0.98, bg_a + 0.04) * alpha)

        self._rounded_rect(cr, x, y, pill_w, pill_h, radius)
        cr.set_source(fill_grad)
        cr.fill()

        # Subtle top inner glass highlight
        sheen_grad = cairo.LinearGradient(x, y + 1.0, x, y + pill_h * 0.42)
        sheen_grad.add_color_stop_rgba(0.0, 1.0, 1.0, 1.0, 0.11 * alpha)
        sheen_grad.add_color_stop_rgba(1.0, 1.0, 1.0, 1.0, 0.0)
        self._rounded_rect(cr, x + 1.0, y + 1.0, pill_w - 2.0, pill_h - 2.0, radius - 1.0)
        cr.set_source(sheen_grad)
        cr.set_line_width(1.0)
        cr.stroke()

        # Crisp outer glass rim border
        border = theme.border or (0.33, 0.33, 0.33)
        self._rounded_rect(cr, x + 0.5, y + 0.5, pill_w - 1.0, pill_h - 1.0, radius - 0.5)
        cr.set_source_rgba(border[0], border[1], border[2], 0.44 * alpha)
        cr.set_line_width(1.0)
        cr.stroke()

    def _draw_status_indicator(
        self,
        cr: cairo.Context,
        cx: float,
        cy: float,
        state: VisualizerState,
        alpha: float,
    ):
        phase = self.state_manager.animation_phase

        if state == VisualizerState.RECORDING:
            dot = theme.recording_dot
            breath = 0.5 + 0.5 * math.sin(phase * 0.85)
            # Expanding soft halo ring
            halo_r = 5.5 + 4.0 * breath
            cr.set_source_rgba(dot[0], dot[1], dot[2], (0.30 - 0.18 * breath) * alpha)
            cr.arc(cx, cy, halo_r, 0, 2.0 * math.pi)
            cr.fill()

            # Crisp core recording dot
            cr.set_source_rgba(dot[0], dot[1], dot[2], (0.88 + 0.12 * breath) * alpha)
            cr.arc(cx, cy, 4.3, 0, 2.0 * math.pi)
            cr.fill()

        elif state == VisualizerState.PAUSED:
            dot = theme.paused_dot
            cr.set_source_rgba(dot[0], dot[1], dot[2], 0.22 * alpha)
            cr.arc(cx, cy, 7.0, 0, 2.0 * math.pi)
            cr.fill()
            cr.set_source_rgba(dot[0], dot[1], dot[2], 0.92 * alpha)
            cr.arc(cx, cy, 4.2, 0, 2.0 * math.pi)
            cr.fill()

        elif state == VisualizerState.PROCESSING:
            accent = theme.bar_left
            r = 6.2
            # Subtle circular track
            cr.set_source_rgba(accent[0], accent[1], accent[2], 0.18 * alpha)
            cr.set_line_width(2.0)
            cr.arc(cx, cy, r, 0, 2.0 * math.pi)
            cr.stroke()

            # Rotating arc spinner
            start_angle = phase * 1.35
            end_angle = start_angle + math.pi * 1.25
            cr.set_source_rgba(accent[0], accent[1], accent[2], 0.95 * alpha)
            cr.set_line_width(2.0)
            cr.set_line_cap(cairo.LINE_CAP_ROUND)
            cr.arc(cx, cy, r, start_angle, end_angle)
            cr.stroke()
            cr.set_line_cap(cairo.LINE_CAP_BUTT)

        elif state == VisualizerState.SUCCESS:
            ok = theme.success_dot
            elapsed = max(0.0, time.time() - self.state_manager.state_changed_at)
            pop = min(1.0, elapsed / 0.16)
            pop_ease = 1.0 - (1.0 - pop) ** 3

            # Soft green badge
            cr.set_source_rgba(ok[0], ok[1], ok[2], 0.20 * pop_ease * alpha)
            cr.arc(cx, cy, 8.0 * pop_ease, 0, 2.0 * math.pi)
            cr.fill()

            # Checkmark stroke
            cr.set_source_rgba(ok[0], ok[1], ok[2], 0.96 * pop_ease * alpha)
            cr.set_line_width(2.0)
            cr.set_line_cap(cairo.LINE_CAP_ROUND)
            cr.set_line_join(cairo.LINE_JOIN_ROUND)
            cr.move_to(cx - 4.0, cy + 0.3)
            cr.line_to(cx - 1.2, cy + 3.2)
            cr.line_to(cx + 4.3, cy - 3.0)
            cr.stroke()
            cr.set_line_cap(cairo.LINE_CAP_BUTT)
            cr.set_line_join(cairo.LINE_JOIN_MITER)

        elif state == VisualizerState.ERROR:
            err = theme.error_dot
            blink = 0.55 + 0.45 * abs(math.sin(phase * 2.2))
            cr.set_source_rgba(err[0], err[1], err[2], 0.24 * blink * alpha)
            cr.arc(cx, cy, 8.0, 0, 2.0 * math.pi)
            cr.fill()
            cr.set_source_rgba(err[0], err[1], err[2], 0.95 * blink * alpha)
            cr.set_line_width(2.0)
            cr.set_line_cap(cairo.LINE_CAP_ROUND)
            cr.move_to(cx - 3.2, cy - 3.2)
            cr.line_to(cx + 3.2, cy + 3.2)
            cr.move_to(cx + 3.2, cy - 3.2)
            cr.line_to(cx - 3.2, cy + 3.2)
            cr.stroke()
            cr.set_line_cap(cairo.LINE_CAP_BUTT)

    def _draw_waveform(
        self,
        cr: cairo.Context,
        start_x: float,
        center_y: float,
        state: VisualizerState,
        alpha: float,
    ):
        text_c = theme.text
        bar_l = theme.bar_left
        bar_r = theme.bar_right
        err_c = theme.error_dot
        ok_c = theme.success_dot

        for i in range(self.num_bars):
            t = i / max(1, self.num_bars - 1)
            height_norm = float(np.clip(self.bar_heights[i], 0.0, 1.0))
            bar_h = self.MIN_HEIGHT + height_norm * (self.MAX_HEIGHT - self.MIN_HEIGHT)
            bar_x = start_x + i * (self.BAR_WIDTH + self.BAR_GAP)
            bar_y = center_y - bar_h / 2.0
            radius = min(self.BAR_WIDTH / 2.0, bar_h / 2.0)

            if state == VisualizerState.RECORDING:
                # Superwhisper signature: crisp bright white/silver bars with subtle
                # accent warmth on high peaks
                acc_r = bar_l[0] * (1.0 - t) + bar_r[0] * t
                acc_g = bar_l[1] * (1.0 - t) + bar_r[1] * t
                acc_b = bar_l[2] * (1.0 - t) + bar_r[2] * t
                tint = 0.22 * height_norm
                r = text_c[0] * (1.0 - tint) + acc_r * tint
                g = text_c[1] * (1.0 - tint) + acc_g * tint
                b = text_c[2] * (1.0 - tint) + acc_b * tint
                bar_alpha = (0.42 + 0.54 * min(1.0, height_norm * 1.4)) * alpha

            elif state == VisualizerState.PROCESSING:
                # Soft accent gradient shimmer across the waveform
                acc_r = bar_l[0] * (1.0 - t) + bar_r[0] * t
                acc_g = bar_l[1] * (1.0 - t) + bar_r[1] * t
                acc_b = bar_l[2] * (1.0 - t) + bar_r[2] * t
                mix = 0.65
                r = text_c[0] * (1.0 - mix) + acc_r * mix
                g = text_c[1] * (1.0 - mix) + acc_g * mix
                b = text_c[2] * (1.0 - mix) + acc_b * mix
                bar_alpha = (0.35 + 0.55 * height_norm) * alpha

            elif state == VisualizerState.PAUSED:
                r, g, b = text_c[0], text_c[1], text_c[2]
                bar_alpha = 0.30 * alpha

            elif state == VisualizerState.SUCCESS:
                r = text_c[0] * 0.4 + ok_c[0] * 0.6
                g = text_c[1] * 0.4 + ok_c[1] * 0.6
                b = text_c[2] * 0.4 + ok_c[2] * 0.6
                bar_alpha = 0.45 * alpha

            else:  # ERROR
                r, g, b = err_c[0], err_c[1], err_c[2]
                bar_alpha = (0.35 + 0.55 * height_norm) * alpha

            if bar_alpha <= 0.01:
                continue

            self._rounded_rect(cr, bar_x, bar_y, self.BAR_WIDTH, bar_h, radius)
            cr.set_source_rgba(r, g, b, bar_alpha)
            cr.fill()

    def _draw_timer(
        self,
        cr: cairo.Context,
        right_edge_x: float,
        center_y: float,
        state: VisualizerState,
        alpha: float,
    ):
        text = self._format_elapsed(self._get_elapsed_seconds())
        cr.select_font_face(
            "monospace",
            cairo.FONT_SLANT_NORMAL,
            cairo.FONT_WEIGHT_NORMAL,
        )
        cr.set_font_size(11.0)
        extents = cr.text_extents(text)
        text_w = extents.width
        text_h = extents.height

        tx = right_edge_x - text_w
        ty = center_y - (extents.y_bearing + text_h / 2.0)

        text_c = theme.text
        dim = 0.66 if state == VisualizerState.RECORDING else 0.42
        cr.set_source_rgba(text_c[0], text_c[1], text_c[2], dim * alpha)
        cr.move_to(tx, ty)
        cr.show_text(text)

    def draw(self, cr: cairo.Context, width: int, height: int):
        x, y, pill_w, pill_h = self._pill_geometry(width, height)
        alpha = self._enter_progress() * self._exit_progress()
        if alpha <= 0.01:
            return

        state = self.state_manager.current_state
        center_y = y + pill_h / 2.0

        # Left zone: status indicator (recording dot / spinner / checkmark)
        indicator_x = x + 22.0
        self._draw_status_indicator(cr, indicator_x, center_y, state, alpha)

        # Center zone: live symmetrical rounded waveform bars
        waveform_w = self.num_bars * self.BAR_WIDTH + (self.num_bars - 1) * self.BAR_GAP
        # Balanced optical center between left indicator (x+38) and right timer (x+pill_w-48)
        wave_area_left = x + 39.0
        wave_area_right = x + pill_w - 50.0
        wave_start_x = wave_area_left + max(0.0, (wave_area_right - wave_area_left - waveform_w) / 2.0)
        self._draw_waveform(cr, wave_start_x, center_y, state, alpha)

        # Right zone: compact elapsed timer
        self._draw_timer(cr, x + pill_w - 15.0, center_y, state, alpha)
