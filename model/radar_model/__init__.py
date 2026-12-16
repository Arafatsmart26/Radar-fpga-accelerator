"""Golden reference model for the radar range-Doppler accelerator.

The model has two layers:

* a floating-point reference (``rdm``, ``cfar``) that defines *what* the
  hardware must compute, and
* bit-accurate fixed-point helpers (``fixed_point``) that will mirror the RTL
  rounding and scaling so outputs can be compared sample for sample.

It also generates test vectors and coefficient ROMs for the RTL.
"""

from . import cfar, fixed_point, params, rdm, scene

__all__ = ["cfar", "fixed_point", "params", "rdm", "scene"]
