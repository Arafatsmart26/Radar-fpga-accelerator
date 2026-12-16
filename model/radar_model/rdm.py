"""Floating-point range-Doppler map reference.

Processing chain (matches the RTL block order):
window -> range FFT -> keep positive bins -> corner turn ->
Doppler FFT -> |X|^2 summed over RX channels.
"""

from __future__ import annotations

import numpy as np

from . import params


def hann(n: int) -> np.ndarray:
    """Periodic Hann window, the form stored in the RTL coefficient ROM."""
    return 0.5 - 0.5 * np.cos(2 * np.pi * np.arange(n) / n)


def range_fft(x: np.ndarray, n_bins: int = params.NUM_RANGE_BINS) -> np.ndarray:
    """Windowed range FFT along fast time. x: (..., n_samples), real."""
    w = hann(x.shape[-1])
    return np.fft.fft(x * w, axis=-1)[..., :n_bins]


def doppler_fft(r: np.ndarray) -> np.ndarray:
    """Doppler FFT along slow time (chirps). r: (rx, chirps, range_bins).

    Returns (rx, doppler_bins, range_bins) with zero velocity centred.
    """
    w = hann(r.shape[-2])[:, None]
    return np.fft.fftshift(np.fft.fft(r * w, axis=-2), axes=-2)


def range_doppler_map(x: np.ndarray) -> np.ndarray:
    """Power map summed over RX channels, shape (doppler_bins, range_bins)."""
    rd = doppler_fft(range_fft(x))
    return np.sum(np.abs(rd) ** 2, axis=0)
