/*
 * Sketsa Arduino Uno (ATmega328P) - Sistem Penerangan Jalan Otomatis
 * Kompatibel penuh dengan protokol serial aplikasi Flutter "Lampu Jalan Otomatis".
 *
 * Koneksi Perangkat Keras:
 * - Sensor LDR (pembagi tegangan) -> Pin Analog A0
 * - Modul Relay / LED Lampu Jalan -> Pin Digital 7 (ubah RELAY_ACTIVE_LOW sesuai modul)
 * - Modul Bluetooth HC-05 / HC-06 (9600 baud):
 *     TX HC-05 -> Pin 10 (RX SoftwareSerial Arduino)
 *     RX HC-05 -> Pin 11 (TX SoftwareSerial Arduino, disarankan pakai pembagi tegangan 5V->3.3V)
 *
 * Protokol Serial (9600 baud, diakhiri '\n'):
 * - Terima: STATUS? | LAMP:ON | LAMP:OFF | MODE:AUTO | MODE:MANUAL | THR:500
 * - Kirim : STATUS,LDR=312,LAMP=ON,MODE=AUTO,THR=500
 */

#include <SoftwareSerial.h>

const int PIN_LDR = A0;
const int PIN_RELAY = 7;
const int PIN_BT_RX = 10; // Sambung ke TX modul HC-05/HC-06
const int PIN_BT_TX = 11; // Sambung ke RX modul HC-05/HC-06

// Ubah ke true jika modul relay aktif saat sinyal LOW
const bool RELAY_ACTIVE_LOW = false;

SoftwareSerial btSerial(PIN_BT_RX, PIN_BT_TX);

bool modeAuto = true;
bool lampOn = false;
int threshold = 500; // Rentang 100 - 900
int lastLdrValue = 500;
String inputBuffer = "";

void applyLampOutput(bool on) {
  lampOn = on;
  if (RELAY_ACTIVE_LOW) {
    digitalWrite(PIN_RELAY, on ? LOW : HIGH);
  } else {
    digitalWrite(PIN_RELAY, on ? HIGH : LOW);
  }
}

void sendStatus() {
  lastLdrValue = analogRead(PIN_LDR);
  String response = "STATUS,LDR=" + String(lastLdrValue) +
                    ",LAMP=" + String(lampOn ? "ON" : "OFF") +
                    ",MODE=" + String(modeAuto ? "AUTO" : "MANUAL") +
                    ",THR=" + String(threshold);
  btSerial.println(response);
  Serial.println("[TX] " + response);
}

void handleCommand(String cmd) {
  cmd.trim();
  if (cmd.length() == 0) return;

  Serial.println("[RX] " + cmd);

  if (cmd == "STATUS?") {
    sendStatus();
  } else if (cmd == "LAMP:ON") {
    // Sesuai protokol: LAMP:ON otomatis mengubah mode ke MANUAL
    modeAuto = false;
    applyLampOutput(true);
    sendStatus();
  } else if (cmd == "LAMP:OFF") {
    // Sesuai protokol: LAMP:OFF otomatis mengubah mode ke MANUAL
    modeAuto = false;
    applyLampOutput(false);
    sendStatus();
  } else if (cmd == "MODE:AUTO") {
    modeAuto = true;
    lastLdrValue = analogRead(PIN_LDR);
    applyLampOutput(lastLdrValue < threshold);
    sendStatus();
  } else if (cmd == "MODE:MANUAL") {
    modeAuto = false;
    sendStatus();
  } else if (cmd.startsWith("THR:")) {
    int newThr = cmd.substring(4).toInt();
    if (newThr >= 100 && newThr <= 900) {
      threshold = newThr;
      if (modeAuto) {
        lastLdrValue = analogRead(PIN_LDR);
        applyLampOutput(lastLdrValue < threshold);
      }
    }
    sendStatus();
  }
}

void setup() {
  pinMode(PIN_RELAY, OUTPUT);
  applyLampOutput(false);

  Serial.begin(9600);
  btSerial.begin(9600);
  inputBuffer.reserve(64);
}

void loop() {
  // Baca sensor LDR dan kendalikan lampu otomatis pada mode AUTO
  lastLdrValue = analogRead(PIN_LDR);
  if (modeAuto) {
    // Histeresis kecil (+-15) mencegah kedip saat cahaya tepat di ambang batas
    if (!lampOn && lastLdrValue < threshold) {
      applyLampOutput(true);
    } else if (lampOn && lastLdrValue >= (threshold + 15)) {
      applyLampOutput(false);
    }
  }

  // Baca perintah serial Bluetooth baris per baris
  while (btSerial.available() > 0) {
    char c = (char)btSerial.read();
    if (c == '\n') {
      handleCommand(inputBuffer);
      inputBuffer = "";
    } else if (c != '\r') {
      inputBuffer += c;
    }
  }

  delay(50);
}
