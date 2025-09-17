#include <TimerOne.h>

constexpr uint8_t SIGNAL_PIN   = A0;
constexpr uint8_t VOLT_DIV_PIN = A1;
constexpr uint8_t TIME_DIV_PIN = A2;
constexpr uint16_t SAMPLE_US   = 100;    // 10 kHz
constexpr uint8_t BUFFER_SIZE  = 64;     // batch size

volatile uint16_t sampleBuffer[BUFFER_SIZE];
volatile uint8_t  bufferHead  = 0;
volatile uint8_t  bufferCount = 0;

void setup() {
  // Speed up ADC: prescaler = 32 (≈500 kHz ADC clock)
  ADCSRA = (ADCSRA & 0xF8) | 0x05;

  Serial.begin(115200);

  // 100 µs timer
  Timer1.initialize(SAMPLE_US);
  Timer1.attachInterrupt(sampleISR);
}

void sampleISR() {
  if (bufferCount < BUFFER_SIZE) {
    sampleBuffer[bufferHead] = analogRead(SIGNAL_PIN);
    bufferHead = (bufferHead + 1) % BUFFER_SIZE;
    bufferCount++;
  }
}

void loop() {
  if (bufferCount >= BUFFER_SIZE) {
    // steal buffer
    noInterrupts();
      uint8_t count = bufferCount;
      uint8_t head  = bufferHead;
      bufferCount   = 0;
      bufferHead    = 0;
    interrupts();

    // send raw samples
    int idx = (head + BUFFER_SIZE - count) % BUFFER_SIZE;
    for (uint8_t i = 0; i < count; i++) {
      uint16_t s = sampleBuffer[(idx + i) % BUFFER_SIZE];
      Serial.write(highByte(s));
      Serial.write(lowByte(s));
    }

    // send knobs once per batch
    uint16_t vDiv = analogRead(VOLT_DIV_PIN);
    uint16_t tDiv = analogRead(TIME_DIV_PIN);
    Serial.write(highByte(vDiv));
    Serial.write(lowByte(vDiv));
    Serial.write(highByte(tDiv));
    Serial.write(lowByte(tDiv));
  }
}
