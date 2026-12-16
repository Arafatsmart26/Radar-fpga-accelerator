"""Synthetic FMCW radar scene, the software twin of the RTL scene generator.

After de-chirping, a point target produces a real beat tone whose frequency
is proportional to range, and whose phase advances from chirp to chirp in
proportion to radial velocity. This module synthesises those beat samples
directly in bin units, so tests can place targets on known range and Doppler
bins and check the detector finds them.
"""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from . import params
from .fixed_point import quantize


@dataclass(frozen=True)
class Target:
    """A point target expressed in FFT bin units."""

    range_bin: float      # beat frequency in range bins, 0 .. NUM_RANGE_BINS
    doppler_bin: float    # Doppler bin, -CHIRPS/2 .. CHIRPS/2
    amplitude: float = 0.25  # linear amplitude, full scale = 1.0
    rx_phase_step: float = 0.0  # extra phase per RX channel (angle), radians


def beat_signal(
    targets: list[Target],
    n_samples: int = params.SAMPLES_PER_CHIRP,
    n_chirps: int = params.CHIRPS_PER_FRAME,
    n_rx: int = params.NUM_RX,
    noise_rms: float = 0.0,
    seed: int | None = 0,
) -> np.ndarray:
    """Return real beat samples with shape (n_rx, n_chirps, n_samples)."""
    rng = np.random.default_rng(seed)
    n = np.arange(n_samples)[None, None, :]
    m = np.arange(n_chirps)[None, :, None]
    rx = np.arange(n_rx)[:, None, None]
    x = np.zeros((n_rx, n_chirps, n_samples))
    for t in targets:
        phase = (
            2 * np.pi * t.range_bin * n / n_samples
            + 2 * np.pi * t.doppler_bin * m / n_chirps
            + t.rx_phase_step * rx
        )
        x += t.amplitude * np.cos(phase)
    if noise_rms > 0:
        x += rng.normal(0.0, noise_rms, x.shape)
    return x


def to_adc(x: np.ndarray, width: int = params.ADC_WIDTH) -> np.ndarray:
    """Quantise a full-scale (+-1.0) signal to signed ADC codes."""
    return quantize(x, width=width, frac=width - 1, saturate=True)
