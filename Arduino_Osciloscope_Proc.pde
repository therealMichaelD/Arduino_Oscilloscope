import processing.serial.*;
import java.util.ArrayList;

Serial myPort;
int[] signalBuffer;

// Runtime adjustable parameters
float verticalScale = 1.0;
int horizontalStep = 1;
int voltDivRaw     = 512;
int timeDivRaw     = 512;

// Triggering
boolean triggerEnabled = true;
int triggerLevel       = 512; // ADC counts 0–1023
boolean waitingForTrigger = true;

// Calibration constants
final float adcResolution = 5.0f / 1023.0f; // V per ADC count
final float sampleDelayUs  = 100.0f;        // µs at fastest Time/Div

// Cursor variables
float vCur1X, vCur2X, hCur1Y, hCur2Y;
boolean draggingV1, draggingV2, draggingH1, draggingH2;
float hitRadius = 10;

// On‑screen menu
ArrayList<Button> buttons;

void setup() {
  size(1000, 600);
  surface.setTitle("Arduino Oscilloscope");
  println("Ports: " + java.util.Arrays.toString(Serial.list()));
  myPort = new Serial(this, Serial.list()[3], 115200);
  myPort.bufferUntil('\n');
  signalBuffer = new int[500];

  // start cursors at 25%/75%
  vCur1X = width * 0.25;
  vCur2X = width * 0.75;
  hCur1Y = height * 0.25;
  hCur2Y = height * 0.75;

  // build simple menu
  buttons = new ArrayList<Button>();
  int mx = 10, my = height - 140;
  buttons.add(new Button("Trig On/Off", mx,       my,    100, 20, () -> {
    triggerEnabled = !triggerEnabled;
    waitingForTrigger = true;
  }));
  buttons.add(new Button("Trig +",      mx,       my+30, 45,  20, () -> {
    triggerLevel = constrain(triggerLevel + 10, 0, 1023);
    waitingForTrigger = true;
  }));
  buttons.add(new Button("Trig -",      mx + 55,  my+30, 45,  20, () -> {
    triggerLevel = constrain(triggerLevel - 10, 0, 1023);
    waitingForTrigger = true;
  }));
  buttons.add(new Button("Reset Cursors", mx,     my+60, 100, 20, () -> {
    resetCursors();
  }));
}

void draw() {
  background(0);
  drawGrid();
  drawVoltDivOverlay();
  drawTimeDivOverlay();
  drawTriggerLine();
  drawWaveform();
  drawCursors();
  drawMeasurements();  // now pixel‑based
  drawLegend();
  drawMenu();
}

void serialEvent(Serial p) {
  String raw = p.readStringUntil('\n');
  if (raw == null) return;
  raw = trim(raw);
  String[] parts = split(raw, ',');
  if (parts.length != 3) return;

  int signal     = int(parts[0]);
  voltDivRaw     = int(parts[1]);
  timeDivRaw     = int(parts[2]);
  // **Flipped mapping here**: knob ↑ → V/div ↑
  verticalScale  = map(voltDivRaw, 0, 1023, 0.2, 2.0);
  horizontalStep = max((int)map(timeDivRaw, 0, 1023, 1, 10), 1);

  // trigger
  if (triggerEnabled && waitingForTrigger) {
    if (signal < triggerLevel) return;
    waitingForTrigger = false;
  }

  // shift buffer
  int shift = horizontalStep;
  if (shift < signalBuffer.length) {
    arrayCopy(signalBuffer, shift, signalBuffer, 0, signalBuffer.length - shift);
    for (int i = signalBuffer.length - shift; i < signalBuffer.length; i++) {
      signalBuffer[i] = signal;
    }
  }
}

void drawGrid() {
  stroke(40);
  // Time divisions
  for (int i = 0; i <= 10; i++) {
    float x = i * width / 10.0;
    line(x, 0, x, height);
  }
  // Voltage divisions
  for (int i = 0; i <= 8; i++) {
    float y = 50 + i * (height - 100) / 8.0;
    line(0, y, width, y);
  }
}

void drawVoltDivOverlay() {
  stroke(255,255,0,100);
  int vDivs = 8;
  float divPx = (height - 100) / (float)vDivs;
  // now V/div = (5 V total ÷ 8) × verticalScale
  float voltsPerDiv = (5.0f / vDivs) * verticalScale;
  for (int i = 0; i <= vDivs; i++) {
    float y = 50 + i * divPx;
    float v = (vDivs/2 - i) * voltsPerDiv;
    fill(255,255,0);
    textAlign(LEFT, CENTER);
    text(nf(v,1,2) + " V", 5, y);
  }
}

void drawTimeDivOverlay() {
  stroke(0,255,255,100);
  float totalTimeMs = sampleDelayUs * horizontalStep * signalBuffer.length / 1000.0;
  float timePerDiv  = totalTimeMs / 10.0;
  for (int i = 0; i <= 10; i++) {
    float x = i * width / 10.0;
    fill(0,255,255);
    textAlign(CENTER, TOP);
    text(nf(i * timePerDiv,1,2) + " ms", x, height - 20);
  }
}

void drawTriggerLine() {
  stroke(255,0,0,150);
  float yTrig = rawToY(triggerLevel);
  line(0, yTrig, width, yTrig);
  fill(255,0,0);
  textAlign(RIGHT, CENTER);
  text((triggerEnabled ? "Trig @ " : "")
       + nf(triggerLevel * adcResolution,1,2) + " V",
       width - 10, yTrig);
}

void drawWaveform() {
  stroke(0,255,0);
  noFill();
  beginShape();
  for (int i = 0; i < signalBuffer.length; i++) {
    float x = map(i, 0, signalBuffer.length - 1, 0, width);
    float y = rawToY(signalBuffer[i]);
    vertex(x, y);
  }
  endShape();
}

// map raw ADC count → screen Y with 0 V at center
float rawToY(int raw) {
  float centerY  = height / 2.0;
  float pixelAmp = (height - 100) / 2.0 * verticalScale;
  float norm     = map(raw, 0, 1023, -1, 1);
  return centerY - norm * pixelAmp;
}

void drawCursors() {
  stroke(200,200,0);
  line(vCur1X, 0, vCur1X, height);
  line(vCur2X, 0, vCur2X, height);
  stroke(200,0,200);
  line(0, hCur1Y, width, hCur1Y);
  line(0, hCur2Y, width, hCur2Y);
}

void drawMeasurements() {
  // ΔV by pixel‑difference × volts‑per‑pixel
  float vDivs       = 8;
  float divPx       = (height - 100) / vDivs;
  float voltsPerDiv = (5.0f / vDivs) * verticalScale;
  float voltsPerPx  = voltsPerDiv / divPx;
  float deltaV      = abs(hCur1Y - hCur2Y) * voltsPerPx;

  // ΔT unchanged
  float totalTimeMs = sampleDelayUs * horizontalStep * signalBuffer.length / 1000.0;
  float deltaT      = abs(vCur2X - vCur1X) / width * totalTimeMs;

  fill(255);
  textAlign(LEFT, BOTTOM);
  text(nf(deltaV,1,2) + " V", vCur2X + 5, min(hCur1Y, hCur2Y));
  text(nf(deltaT,1,2) + " ms", min(vCur1X, vCur2X), hCur2Y + 15);
}

void drawLegend() {
  int pw = 200, ph = 60;
  int px = width - pw - 10, py = 10;
  noStroke(); fill(0,150); rect(px,py,pw,ph,8);
  fill(255); textSize(14); textAlign(LEFT, TOP);
  text("Volt/Div: " + voltDivRaw, px+8, py+8);
  text("Time/Div: " + timeDivRaw, px+8, py+28);
  text("Trig On/Off via button",   px+8, py+48);
}

void drawMenu() {
  for (Button b : buttons) {
    b.display();
  }
}

void mousePressed() {
  for (Button b : buttons) {
    if (b.isMouseOver()) { b.click(); return; }
  }
  if (abs(mouseX - vCur1X) < hitRadius) draggingV1 = true;
  else if (abs(mouseX - vCur2X) < hitRadius) draggingV2 = true;
  else if (abs(mouseY - hCur1Y) < hitRadius) draggingH1 = true;
  else if (abs(mouseY - hCur2Y) < hitRadius) draggingH2 = true;
}

void mouseDragged() {
  if (draggingV1) vCur1X = constrain(mouseX, 0, width);
  if (draggingV2) vCur2X = constrain(mouseX, 0, width);
  if (draggingH1) hCur1Y = constrain(mouseY, 0, height);
  if (draggingH2) hCur2Y = constrain(mouseY, 0, height);
}

void mouseReleased() {
  draggingV1 = draggingV2 = draggingH1 = draggingH2 = false;
  waitingForTrigger = true;
}

void resetCursors() {
  vCur1X = width * 0.25;  vCur2X = width * 0.75;
  hCur1Y = height * 0.25; hCur2Y = height * 0.75;
}

// simple Button class
class Button {
  String label; float x,y,w,h; Runnable action;
  Button(String l, float x, float y, float w, float h, Runnable a){
    label=l; this.x=x; this.y=y; this.w=w; this.h=h; action=a;
  }
  void display(){
    noStroke(); fill(50,200); rect(x,y,w,h,5);
    fill(255); textAlign(CENTER,CENTER); textSize(12);
    text(label, x+w/2, y+h/2);
  }
  boolean isMouseOver(){
    return mouseX>=x && mouseX<=x+w && mouseY>=y && mouseY<=y+h;
  }
  void click(){ action.run(); }
}
