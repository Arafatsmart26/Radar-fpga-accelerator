"""Make the radar_model package importable when running pytest from root."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
