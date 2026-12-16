# PC software

Host-side tools that talk to the board over USB-UART (planned for M2):

- `regtool.py`: read and write accelerator registers through the UART bridge.
- `viewer.py`: live range-Doppler and detection viewer.
- `hil.py`: hardware-in-the-loop runner that loads test frames, reads results
  back and compares them with the golden model in `model/`.
