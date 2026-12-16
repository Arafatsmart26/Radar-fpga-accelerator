"""2D cell-averaging CFAR reference.

For every cell under test (CUT), the noise level is the mean of the training
cells in a rectangular window around it, excluding a guard region. A
detection is declared when CUT > scale * noise. Edges wrap in Doppler
(circular after the FFT) and are skipped in range, which is how the RTL line
buffers behave.
"""

from __future__ import annotations

import numpy as np


def ca_cfar_2d(
    power: np.ndarray,
    guard: tuple[int, int] = (1, 1),
    train: tuple[int, int] = (4, 4),
    scale: float = 12.0,
) -> np.ndarray:
    """Return a boolean detection mask with the shape of ``power``.

    power: (doppler_bins, range_bins). guard/train: (doppler, range) half
    widths in cells.
    """
    n_d, n_r = power.shape
    gd, gr = guard
    td, tr = train
    hd, hr = gd + td, gr + tr
    det = np.zeros_like(power, dtype=bool)
    padded = np.pad(power, ((hd, hd), (0, 0)), mode="wrap")
    n_train = (2 * hd + 1) * (2 * hr + 1) - (2 * gd + 1) * (2 * gr + 1)
    for r in range(hr, n_r - hr):
        for d in range(n_d):
            win = padded[d : d + 2 * hd + 1, r - hr : r + hr + 1]
            inner = win[td : td + 2 * gd + 1, tr : tr + 2 * gr + 1]
            noise = (win.sum() - inner.sum()) / n_train
            det[d, r] = power[d, r] > scale * noise
    return det


def detections(mask: np.ndarray) -> list[tuple[int, int]]:
    """List of (doppler_bin, range_bin) with Doppler re-centred on zero."""
    n_d = mask.shape[0]
    return [(int(d) - n_d // 2, int(r)) for d, r in zip(*np.nonzero(mask))]
