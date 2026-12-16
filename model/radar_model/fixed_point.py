"""Fixed-point helpers that mirror RTL arithmetic.

Conventions (match these in RTL):
* Signed two's complement, ``width`` total bits, ``frac`` fractional bits.
* Rounding is round-half-up (add half an LSB, then floor), which maps to a
  single adder in hardware. Saturation clamps to the representable range.
"""

from __future__ import annotations

import numpy as np


def int_range(width: int) -> tuple[int, int]:
    """Return (min, max) of a signed ``width``-bit integer."""
    return -(1 << (width - 1)), (1 << (width - 1)) - 1


def quantize(x, width: int, frac: int, saturate: bool = True) -> np.ndarray:
    """Quantize real values to signed integers with ``frac`` fractional bits."""
    scaled = np.floor(np.asarray(x, dtype=np.float64) * (1 << frac) + 0.5)
    lo, hi = int_range(width)
    if saturate:
        scaled = np.clip(scaled, lo, hi)
    elif np.any((scaled < lo) | (scaled > hi)):
        raise OverflowError(f"value does not fit in {width} bits")
    return scaled.astype(np.int64)


def dequantize(q, frac: int) -> np.ndarray:
    """Convert fixed-point integers back to real values."""
    return np.asarray(q, dtype=np.float64) / (1 << frac)


def round_shift(q, shift: int) -> np.ndarray:
    """Arithmetic right shift with round-half-up, as done in the FFT stages."""
    q = np.asarray(q, dtype=np.int64)
    if shift <= 0:
        return q << (-shift)
    return (q + (1 << (shift - 1))) >> shift


def sqnr_db(reference, test) -> float:
    """Signal-to-quantisation-noise ratio of ``test`` against ``reference``."""
    reference = np.asarray(reference)
    noise = reference - np.asarray(test)
    p_sig = np.mean(np.abs(reference) ** 2)
    p_noise = np.mean(np.abs(noise) ** 2)
    if p_noise == 0:
        return float("inf")
    return float(10.0 * np.log10(p_sig / p_noise))
