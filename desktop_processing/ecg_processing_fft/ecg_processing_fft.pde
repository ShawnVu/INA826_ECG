// Processing Real-Time ECG Waveform & 1024-Point FFT Visualizer
// Pairs with desktop_processing/ecg_serial_pico2/ecg_serial_pico2.ino
// (or standalone_oled/ecg_battery_oled_pico2/ecg_battery_oled_pico2.ino over USB).
// Press SPACE to save the current 1024-sample ECG window to a .txt file.

import processing.serial.*;

Serial myPort;
final int HEIGHT = 600;
final int WIDTH = 1024;

// Holds all 1024 data points displayed across the window
float[] heartBeatData = new float[WIDTH];
boolean newData = false;

float[][] Fdata = new float[WIDTH][2];
float fourierAmp = 5000;
int real = 0, imag = 1;
int forward = 1, rev = -1;

void settings() {
  size(WIDTH, HEIGHT);
}

void setup() {
  printArray(Serial.list());
  // Update index if your Pico 2 appears on a different serial port
  String portName = Serial.list()[2];
  myPort = new Serial(this, portName, 1000000);

  for (int i = 0; i < WIDTH; i++) {
    heartBeatData[i] = 0;
  }
  background(255);
  myPort.bufferUntil('A');  // Buffer until frame delimiter 'A'
}

void draw() {
  if (newData) {
    background(255);
    stroke(0, 0, 0);  // Black ECG trace
    noFill();
    fillFData();

    // Draw ECG trace across the window
    for (int x = 1; x < WIDTH; x++) {
      float yPrev = map(heartBeatData[x - 1], 0, 3.3, HEIGHT, 0);
      float yCurr = map(heartBeatData[x], 0, 3.3, HEIGHT, 0);
      line(x - 1, yPrev, x, yCurr);
    }

    // Compute and overlay 1024-point FFT magnitude spectrum in red
    FFT(forward, 10);
    stroke(255, 0, 0);
    for (int c = 0; c < WIDTH / 2; c++) {
      // Frequency axis spans 0 to Fs/2 across WIDTH/2 bins; step by 2 px to fill width
      float mag = sqrt(Fdata[c][real] * Fdata[c][real] + Fdata[c][imag] * Fdata[c][imag]);
      line(c * 2, height, c * 2, height - fourierAmp * mag);
    }
    newData = false;
  }
}

void serialEvent(Serial port) {
  String inputString = port.readStringUntil('A');
  if (inputString != null) {
    inputString = trim(inputString);
    String[] receivedData = split(inputString, '\n');

    if (receivedData.length > 1) {
      int numNewData = min(receivedData.length - 1, WIDTH);

      // Shift history left
      for (int i = 0; i < WIDTH - numNewData; i++) {
        heartBeatData[i] = heartBeatData[i + numNewData];
      }

      // Append new samples on the right (guarding against malformed first-packet fragments)
      for (int i = 0; i < numNewData; i++) {
        float val = float(receivedData[i]);
        if (!Float.isNaN(val)) {
          heartBeatData[WIDTH - numNewData + i] = val;
        }
      }

      newData = true;
    }
  }
}

// Press spacebar to export the current ECG trace to a text file
void keyPressed() {
  if (key == ' ') {
    String filename = "ECG_Trace_" + day() + "_" + millis() + ".txt";
    PrintWriter output = createWriter(filename);
    for (int i = 0; i < heartBeatData.length; i++) {
      output.println(heartBeatData[i]);
    }
    output.flush();
    output.close();
    println("Data saved to: " + filename);
  }
}

void fillFData() {
  for (int i = 0; i < WIDTH; i++) {
    Fdata[i][0] = heartBeatData[i];
    Fdata[i][1] = 0;
  }
}

// 1-D In-Place Fast Fourier Transform (provided by Dr. Jacob Schmidt, UCLA BE 121)
// Acts on Fdata[pts][2] where pts = 2^m (e.g. m = 10 for 1024 points).
// Fdata[i][0] = real (cosine), Fdata[i][1] = imaginary (sine).
// dir = 1 for forward FFT, -1 for inverse FFT.
void FFT(int dir, int m) {
  int n, i, i1, j, k, i2, l, l1, l2;
  float c1, c2, tx, ty, t1, t2, u1, u2, z;

  n = 1;
  for (i = 0; i < m; i++) {
    n *= 2;
  }

  // Bit-reversal permutation
  i2 = n >> 1;
  j = 0;
  for (i = 0; i < n - 1; i++) {
    if (i < j) {
      tx = Fdata[i][0];
      ty = Fdata[i][1];
      Fdata[i][0] = Fdata[j][0];
      Fdata[i][1] = Fdata[j][1];
      Fdata[j][0] = tx;
      Fdata[j][1] = ty;
    }
    k = i2;
    while (k <= j) {
      j -= k;
      k >>= 1;
    }
    j += k;
  }

  // Butterfly stages
  c1 = -1.0;
  c2 = 0.0;
  l2 = 1;
  for (l = 0; l < m; l++) {
    l1 = l2;
    l2 <<= 1;
    u1 = 1.0;
    u2 = 0.0;
    for (j = 0; j < l1; j++) {
      for (i = j; i < n; i += l2) {
        i1 = i + l1;
        t1 = u1 * Fdata[i1][0] - u2 * Fdata[i1][1];
        t2 = u1 * Fdata[i1][1] + u2 * Fdata[i1][0];
        Fdata[i1][0] = Fdata[i][0] - t1;
        Fdata[i1][1] = Fdata[i][1] - t2;
        Fdata[i][0] += t1;
        Fdata[i][1] += t2;
      }
      z = u1 * c1 - u2 * c2;
      u2 = u1 * c2 + u2 * c1;
      u1 = z;
    }
    c2 = sqrt((1.0 - c1) / 2.0);
    if (dir == 1) {
      c2 = -c2;
    }
    c1 = sqrt((1.0 + c1) / 2.0);
  }

  // Forward scaling
  if (dir == 1) {
    for (i = 0; i < n; i++) {
      Fdata[i][0] /= n;
      Fdata[i][1] /= n;
    }
  }
}
