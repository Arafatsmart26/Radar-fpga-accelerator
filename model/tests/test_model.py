"""Sanity tests for the golden model."""

import re
from pathlib import Path

import numpy as np
import pytest

from radar_model import cfar, fixed_point, params, rdm, scene

REPO = Path(__file__).resolve().parents[2]


def test_params_match_rtl_package():
    """Python params must equal the localparams in rtl/pkg/radar_pkg.sv."""
    text = (REPO / "rtl/pkg/radar_pkg.sv").read_text()
    found = {
        name: int(value.replace("_", ""))
        for name, value in re.findall(
            r"localparam\s+int\s+unsigned\s+(\w+)\s*=\s*([\d_]+)\s*;", text
        )
    }
    for sv_name, py_name in params.SV_NAME_MAP.items():
        assert sv_name in found, f"{sv_name} missing from radar_pkg.sv"
        assert found[sv_name] == getattr(params, py_name), sv_name


@pytest.mark.parametrize(
    "targets",
    [
        [scene.Target(range_bin=40, doppler_bin=10)],
        [scene.Target(range_bin=20, doppler_bin=-5, amplitude=0.2),
         scene.Target(range_bin=90, doppler_bin=3, amplitude=0.1)],
    ],
)
def test_targets_detected_at_expected_cells(targets):
    x = scene.beat_signal(targets, noise_rms=0.01, seed=1)
    adc = scene.to_adc(x) / (1 << (params.ADC_WIDTH - 1))
    power = rdm.range_doppler_map(adc)
    assert power.shape == (params.CHIRPS_PER_FRAME, params.NUM_RANGE_BINS)

    hits = set(cfar.detections(cfar.ca_cfar_2d(power, scale=20.0)))
    for t in targets:
        assert (t.doppler_bin, t.range_bin) in hits
    # Hann sidelobes may add a few neighbours; no false alarms far away.
    for d, r in hits:
        assert any(abs(d - t.doppler_bin) <= 2 and abs(r - t.range_bin) <= 2
                   for t in targets), (d, r)


def test_quantize_round_and_saturate():
    q = fixed_point.quantize([0.5, -1.0, 0.99999, 2.0], width=12, frac=11)
    assert q.tolist() == [1024, -2048, 2047, 2047]


def test_round_shift_matches_float_rounding():
    vals = np.arange(-64, 64)
    assert np.array_equal(fixed_point.round_shift(vals, 2),
                          np.floor(vals / 4 + 0.5).astype(np.int64))


def test_adc_sqnr_is_close_to_theory():
    x = scene.beat_signal([scene.Target(37.3, 0, amplitude=0.9)], n_rx=1)
    q = scene.to_adc(x) / (1 << (params.ADC_WIDTH - 1))
    # 6.02*N + 1.76 dB for a full-scale sine, minus the back-off.
    assert fixed_point.sqnr_db(x, q) > 6.02 * params.ADC_WIDTH + 1.76 - 3
