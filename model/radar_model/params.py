"""System parameters. Must match rtl/pkg/radar_pkg.sv (checked by a test)."""

# Frame geometry
NUM_RX = 2
SAMPLES_PER_CHIRP = 256
NUM_RANGE_BINS = 128
CHIRPS_PER_FRAME = 64

# Word lengths
ADC_WIDTH = 12
CPLX_COMP_WIDTH = 16
CPLX_WIDTH = 2 * CPLX_COMP_WIDTH
POWER_WIDTH = 32

# Clocking (Hz)
BOARD_CLK_HZ = 100_000_000
DSP_CLK_HZ = 200_000_000
PIX_CLK_HZ = 25_000_000

# Map from the SystemVerilog localparam name to the Python name above.
SV_NAME_MAP = {
    "NumRx": "NUM_RX",
    "SamplesPerChirp": "SAMPLES_PER_CHIRP",
    "NumRangeBins": "NUM_RANGE_BINS",
    "ChirpsPerFrame": "CHIRPS_PER_FRAME",
    "AdcWidth": "ADC_WIDTH",
    "CplxCompWidth": "CPLX_COMP_WIDTH",
    "PowerWidth": "POWER_WIDTH",
    "BoardClkHz": "BOARD_CLK_HZ",
    "DspClkHz": "DSP_CLK_HZ",
    "PixClkHz": "PIX_CLK_HZ",
}
