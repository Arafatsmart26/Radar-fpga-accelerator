// -----------------------------------------------------------------------------
// radar_pkg.sv
//
// Single source of truth for system-level parameters of the radar
// range-Doppler accelerator. The Python golden model mirrors these values in
// model/radar_model/params.py, and a unit test checks the two stay in sync.
//
// Baseline targets come from docs/spec/system_spec.md.
// -----------------------------------------------------------------------------

package radar_pkg;

  // ---------------------------------------------------------------------------
  // Frame geometry
  // ---------------------------------------------------------------------------
  localparam int unsigned NumRx            = 2;    // receive channels
  localparam int unsigned SamplesPerChirp  = 256;  // real ADC samples per chirp
  localparam int unsigned NumRangeBins     = 128;  // positive half of real FFT
  localparam int unsigned ChirpsPerFrame   = 64;   // Doppler FFT size

  // ---------------------------------------------------------------------------
  // Word lengths (to be refined by the SQNR study, see docs/spec)
  // ---------------------------------------------------------------------------
  localparam int unsigned AdcWidth         = 12;   // signed ADC sample width
  localparam int unsigned CplxCompWidth    = 16;   // width of I or Q after FFT
  localparam int unsigned CplxWidth        = 2 * CplxCompWidth;
  localparam int unsigned PowerWidth       = 32;   // |X|^2 accumulator width

  // ---------------------------------------------------------------------------
  // Clocking (nominal frequencies in Hz, used by docs and testbenches)
  // ---------------------------------------------------------------------------
  localparam int unsigned BoardClkHz       = 100_000_000;
  localparam int unsigned DspClkHz         = 200_000_000;
  localparam int unsigned PixClkHz         = 25_000_000;

endpackage : radar_pkg
