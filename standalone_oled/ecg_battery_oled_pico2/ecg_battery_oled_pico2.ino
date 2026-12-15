// Standalone 9 V Battery-Powered Lead II ECG Firmware
// Board: Raspberry Pi Pico 2 (RP2350)
// Display: 128x64 SSD1306 I2C OLED (SDA = GP16, SCL = GP17, addr = 0x3C)
// Input: INA826 two-stage AFE output on GP26 (ADC0, 12-bit)
// Also mirrors readings over USB Serial (1 Mbaud) for optional Processing comparison.

#include <Wire.h>
#include <Adafruit_GFX.h>
#include <Adafruit_SSD1306.h>

#define SCREEN_WIDTH 128
#define SCREEN_HEIGHT 64
#define OLED_RESET -1
#define SCREEN_ADDRESS 0x3C

Adafruit_SSD1306 display(SCREEN_WIDTH, SCREEN_HEIGHT, &Wire, OLED_RESET);

const uint8_t electrodePin = 26;  // GP26 (ADC0)
int count = 0;
const int maxCount = 3;           // Batch 3 samples per OLED redraw to avoid I2C blocking
const uint32_t delayTime = 5000;  // 5 ms continuous ADC averaging window (~200 Hz)
const float minVoltage = 1.4f;    // Vertical display window: 1.4 V to 3.3 V

float ecgReadings[SCREEN_WIDTH] = {0};

float mapFloat(float x, float in_min, float in_max, float out_min, float out_max) {
  return (x - in_min) * (out_max - out_min) / (in_max - in_min) + out_min;
}

void drawECG() {
  for (int i = 1; i < SCREEN_WIDTH; i++) {
    int yPrev = (int)mapFloat(ecgReadings[i - 1], minVoltage, 3.3f, SCREEN_HEIGHT, 0);
    int yCurr = (int)mapFloat(ecgReadings[i], minVoltage, 3.3f, SCREEN_HEIGHT, 0);
    display.drawLine(i - 1, yPrev, i, yCurr, SSD1306_WHITE);
  }
}

void setup() {
  Serial.begin(1000000);
  delay(1000);

  Wire.setSDA(16);
  Wire.setSCL(17);
  analogReadResolution(12);

  if (!display.begin(SSD1306_SWITCHCAPVCC, SCREEN_ADDRESS)) {
    for (;;);  // Halt if OLED initialization fails
  }
  display.clearDisplay();
  display.display();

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

    // Shift display buffer left by one pixel and append newest reading
    for (int i = 0; i < SCREEN_WIDTH - 1; i++) {
      ecgReadings[i] = ecgReadings[i + 1];
    }
    ecgReadings[SCREEN_WIDTH - 1] = voltage;

    // Mirror over USB Serial for optional side-by-side Processing validation
    Serial.printf("%f\n", voltage);
    count++;

    if (count % maxCount == 0) {
      display.clearDisplay();
      drawECG();
      display.display();
      Serial.printf("A\n");
    }
  }
}

void loop() {
}
