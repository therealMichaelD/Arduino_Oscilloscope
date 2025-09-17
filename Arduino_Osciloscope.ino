const int signalPin = A0;
const int voltDivPin = A1;
const int timeDivPin = A2;

void setup() {
  Serial.begin(115200); // Use high baud rate for faster data
}

void loop() {
  int signal = analogRead(signalPin);
  int voltDiv = analogRead(voltDivPin);
  int timeDiv = analogRead(timeDivPin);

  Serial.print(signal);
  Serial.print(",");
  Serial.print(voltDiv);
  Serial.print(",");
  Serial.println(timeDiv);

  delayMicroseconds(100); // ~10kHz sampling rate
}
