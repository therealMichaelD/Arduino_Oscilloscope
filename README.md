# Arduino oscilloscope

A low-cost oscilloscope built from an Arduino and a Processing display. The Arduino samples a signal on A0 at roughly 10 kHz and reads two potentiometers for volts per division and time per division. The Processing app draws the trace with a grid, an adjustable trigger and measurement cursors.

![Oscilloscope display showing a sampled waveform with cursors and trigger level](images/scope.png)

## Files

| File | What it does |
|---|---|
| `Arduino_Osciloscope.ino` | Samples the signal (A0) and the volts/div (A1) and time/div (A2) knobs, and streams them over serial at 115200 baud |
| `Arduino_Osciloscope_Proc.pde` | Processing display: scaled trace, grid labels, trigger on/off and level, and two cursors that read off time and voltage differences |
| `New_Arduino_Oscilloscope/` | A newer revision of the sketch |

## Run it

1. Flash `Arduino_Osciloscope.ino` to an Arduino Uno or similar board. Connect the signal to A0 and two potentiometers to A1 and A2.
2. Open `Arduino_Osciloscope_Proc.pde` in Processing, set the serial port index in `setup()`, and run it.

The Arduino's ADC reads 0 to 5 V, so scale or offset larger or negative signals before they reach A0.

More photos and write-up: [michaeldang.me](https://michaeldang.me/projects).
