# INA826 Three-Electrode Lead I ECG

A three-electrode electrocardiogram (ECG) built around a Texas Instruments **INA826** instrumentation amplifier, active right-leg drive (RLD), and a **Raspberry Pi Pico 2 (RP2350)**.

This repository contains both stages of the project developed for UCLA BE 121 (Biomedical Instrumentation):

1. **`desktop_processing/`** — Desktop-tethered version streaming 12-bit oversampled ECG readings over USB serial (1 Mbaud) to a **Processing** sketch with real-time waveform plotting, 1024-point FFT spectrum overlay, and spacebar trace export.
2. **`standalone_oled/`** — Standalone, **9 V battery-powered** Lead I ECG using an **LM317** linear regulator (`9 V -> 3.38 V`) and a **128×64 SSD1306 I2C OLED** rendering live P, QRS, and T waves with no laptop or mains connection (while still optionally mirroring over USB serial for side-by-side Processing validation).

---

## Hardware Overview

* **Analog Front End (AFE):** Adapted from the **Texas Instruments INA826 datasheet** reference ECG application circuit (two-stage amplification, active right-leg drive to cancel 60 Hz common-mode interference, and an integrator feedback loop holding the idle DC baseline at mid-rail, ~1.65 V).
* **Microcontroller:** Raspberry Pi Pico 2 (`RP2350`), sampling the AFE output on `GP26` (`ADC0`) at 12-bit resolution.
* **Isolated Battery Supply (Standalone OLED version):** 9 V battery regulated down to ~3.38 V via an **LM317** (`R1 = 300 Ω`, `R2 = 511 Ω`, `0.1 µF` input decoupling cap, `1 µF` output decoupling cap; `V_out = 1.25 V * (1 + R2 / R1) ≈ 3.38 V`).
* **Display (Standalone OLED version):** 128×64 `SSD1306` I2C OLED (`0x3C`) wired to `3V3`, `GND`, `GP16` (`SDA`), and `GP17` (`SCL`).

---

## Repository Structure

```text
INA826_ECG/
├── desktop_processing/
│   ├── ecg_serial_pico2/
│   │   └── ecg_serial_pico2.ino      # RP2350 12-bit oversampled USB-serial firmware
│   └── ecg_processing_fft/
│       └── ecg_processing_fft.pde    # Processing live ECG trace + 1024-pt FFT + TXT logger
├── standalone_oled/
│   └── ecg_battery_oled_pico2/
│       └── ecg_battery_oled_pico2.ino # RP2350 5 ms avg + 3-pt batched SSD1306 OLED firmware
├── LICENSE
└── README.md
```

---

## Getting Started

### Prerequisites
* **Arduino IDE** with the [arduino-pico (Earle Philhower)](https://arduino-pico.readthedocs.io/en/latest/) board package installed (`Raspberry Pi Pico 2`).
* For `standalone_oled/`: install **Adafruit GFX Library** and **Adafruit SSD1306** via the Arduino Library Manager.
* For `desktop_processing/`: install [Processing 4](https://processing.org/).

### 1. Desktop Processing + FFT Version
1. Flash `desktop_processing/ecg_serial_pico2/ecg_serial_pico2.ino` to the Raspberry Pi Pico 2 (samples at ~312.5 Hz using a 3.2 ms continuous ADC averaging window and sends batches of **5 points** per `'A'` frame delimiter for ~62.5 redraws/s, matching Processing's 60 fps display rate and showing ~3 heartbeats across the 1024-pixel window).
2. Open `desktop_processing/ecg_processing_fft/ecg_processing_fft.pde` in Processing.
3. Run the sketch once to inspect `printArray(Serial.list())` in the console, update `Serial.list()[...]` to match your Pico 2 COM port, and run again.
4. Press **`Space`** at any time to save the current 1024-sample window to `ECG_Trace_<day>_<millis>.txt`.

### 2. Standalone 9 V Battery + OLED Version
1. Verify the LM317 output rail (~3.38 V) with a multimeter before connecting the Pico 2.
2. Wire the SSD1306 OLED (`VIN -> 3V3`, `GND -> GND`, `SDA -> GP16`, `SCL -> GP17`) and connect the INA826 AFE output to `GP26`.
3. Flash `standalone_oled/ecg_battery_oled_pico2/ecg_battery_oled_pico2.ino`.
   * Uses a **5 ms** continuous ADC averaging window (`~200 Hz` effective sample rate) and batches **3 samples per I2C OLED redraw** to prevent I2C blocking while keeping a smooth ~2 s sweep.
   * Remaps `1.4–3.3 V` across the 64-pixel vertical height so P and T waves remain legible.
4. Disconnect USB and power from the 9 V battery for mains-isolated operation (or keep USB connected to compare live against the Processing visualizer).

---

## Acknowledgments & Attribution
* ECG instrumentation amplifier and active right-leg drive circuit adapted from the **Texas Instruments INA826** datasheet reference application circuit.
* 1-D FFT routine in `ecg_processing_fft.pde` provided by **Dr. Jacob Schmidt** (UCLA BE 121).
* Developed as part of **UCLA BE 121 (Biomedical Instrumentation)**.
