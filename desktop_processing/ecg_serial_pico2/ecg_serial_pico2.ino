// RP2350 (Raspberry Pi Pico 2) Serial ECG Acquisition Firmware
// Streams 12-bit continuous-averaged voltages over USB serial (1 Mbaud)
// to desktop_processing/ecg_processing_fft/ecg_processing_fft.pde.

const uint8_t electrodePin = 26;  // GP26 (ADC0) connected to INA826 AFE output
int count = 0;
const int maxCount = 5;           // Batch 5 samples per 'A' delimiter (~62.5 redraws/s for 60 fps Processing)
const uint32_t delayTime = 3200;  // Averaging window in microseconds (~312.5 samples/s)

void setup() {
  Serial.begin(1000000);
  while (!Serial);
  analogReadResolution(12);

  while (1) {
    uint32_t currentTime = micros();
    uint16_t numAverages = 0;
    uint32_t sum = 0;

    while ((micros() - currentTime) < delayTime) {
      sum += analogRead(electrodePin);
      numAverages++;
    }

    float average = float(sum) / float(numAverages);
    float voltage = average * 3.3f / 4095.0f;

    // Send averaged voltage reading over Serial
    Serial.printf("%f\n", voltage);
    count++;

    // Every maxCount points, send 'A' delimiter to trigger Processing redraw
    if (count >= maxCount) {
      Serial.print('A');
      count = 0;
    }
  }
}

void loop() {
}
