"""Make tb/lib importable for cocotb tests and pytest runners."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
