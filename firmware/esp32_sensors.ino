#include <WiFi.h>
#include <WiFiClient.h>
#include <DHT.h>
#include <ESP32Servo.h>
#include "Adafruit_MQTT.h"
#include "Adafruit_MQTT_Client.h"
#include <ArduinoJson.h>

// WiFi credentials
const char* ssid = "wifi";
const char* password = "12345678";

// Adafruit IO credentials
const char* adafruit_broker = "io.adafruit.com";
const int adafruit_port = 1883;
#define IO_USERNAME "IO_USERNAME"
#define IO_KEY "IO_USERNAME"

// DHT11 pin and type
#define DHTPIN 19
#define DHTTYPE DHT11
DHT dht(DHTPIN, DHTTYPE);

// Ultrasonic sensor pins
#define TRIG_PIN 5
#define ECHO_PIN 18

// Flame sensor pin
#define FLAME_PIN 14

// Servo and Relay pins
#define relayPin 26
#define servoPin 27
Servo servo;
int servoPosition = 0;

// Buzzer and LED pins
#define buzzerPin 17
#define ledPin 21

WiFiClient client;
Adafruit_MQTT_Client mqtt(&client, adafruit_broker, adafruit_port, IO_USERNAME, IO_KEY);

// MQTT topics (feed names)
Adafruit_MQTT_Publish temperature = Adafruit_MQTT_Publish(&mqtt, "thup/feeds/temperature");
Adafruit_MQTT_Publish humidity = Adafruit_MQTT_Publish(&mqtt, "thup/feeds/humidity");
Adafruit_MQTT_Publish distance = Adafruit_MQTT_Publish(&mqtt, "thup/feeds/distance");
Adafruit_MQTT_Publish flameStatus = Adafruit_MQTT_Publish(&mqtt, "thup/feeds/flameStatus");
Adafruit_MQTT_Publish fanStatus = Adafruit_MQTT_Publish(&mqtt, "thup/feeds/fanStatus");
Adafruit_MQTT_Publish doorStatus = Adafruit_MQTT_Publish(&mqtt, "thup/feeds/doorStatus");
//Adafruit_MQTT_Publish buzzerStatus = Adafruit_MQTT_Publish(&mqtt, "thup/feeds/buzzerStatus");
Adafruit_MQTT_Publish ledStatus = Adafruit_MQTT_Publish(&mqtt, "thup/feeds/ledStatus");
Adafruit_MQTT_Subscribe voiceCommand = Adafruit_MQTT_Subscribe(&mqtt, "thup/feeds/voice");


long lastMsg = 0;
const long interval = 20000;

void setup_wifi() {
  Serial.print("Connecting to WiFi...");
  WiFi.begin(ssid, password);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("Connected to WiFi");
}

void reconnect() {
  while (!mqtt.connected()) {
    Serial.print("Attempting MQTT connection...");
    if (mqtt.connect()) {
      Serial.println("Connected to MQTT");
      mqtt.subscribe(&voiceCommand);
    } else {
      Serial.print("Failed, rc=");
      Serial.println(mqtt.connectErrorString(mqtt.connect()));
      delay(5000);
    }
  }
}

float getUltrasonicDistance() {
  digitalWrite(TRIG_PIN, LOW);
  delayMicroseconds(2);
  digitalWrite(TRIG_PIN, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG_PIN, LOW);
  long duration = pulseIn(ECHO_PIN, HIGH);
  return duration * 0.034 / 2;
}

void sendData() {
  float h = dht.readHumidity();
  float t = dht.readTemperature();
  float distanceValue = getUltrasonicDistance();
  int flameStatusValue = digitalRead(FLAME_PIN);
//  bool buzzerStatusValue = digitalRead(buzzerPin);
  bool ledStatusValue = digitalRead(ledPin);
  bool fanStatusValue = digitalRead(relayPin);
  bool doorStatusValue = (servoPosition == 90);

  if (isnan(t) || isnan(h)) {
    Serial.println("Failed to read from DHT sensor!");
    return;
  }

  temperature.publish(t);
  humidity.publish(h);
  distance.publish(distanceValue);
  flameStatus.publish(flameStatusValue);
  fanStatus.publish(fanStatusValue);
  doorStatus.publish(doorStatusValue);
//  buzzerStatus.publish(buzzerStatusValue);
  ledStatus.publish(ledStatusValue);

  delay(5000);

  Serial.println("Data sent to Adafruit IO feeds");
}

void controlDevices(String command) {
  if (command == "led_on") {
    digitalWrite(ledPin, HIGH);
  } else if (command == "led_off") {
    digitalWrite(ledPin, LOW);
  } else if (command == "fan_on") {
    digitalWrite(relayPin, HIGH);
  } else if (command == "fan_off") {
    digitalWrite(relayPin, LOW);
  } else if (command == "unlock") {
    servo.write(90);
    servoPosition = 90;
  } else if (command == "lock") {
    servo.write(0);
    servoPosition = 0;
  } else {
    Serial.println("Invalid command");
  }
}


void setup() {
  Serial.begin(115200);
  dht.begin();
  servo.attach(servoPin);
  pinMode(TRIG_PIN, OUTPUT);
  pinMode(ECHO_PIN, INPUT);
  pinMode(FLAME_PIN, INPUT);
  pinMode(buzzerPin, OUTPUT);
  pinMode(ledPin, OUTPUT);
  pinMode(relayPin, OUTPUT);

  setup_wifi();
  mqtt.subscribe(&voiceCommand);
}

void loop() {
  if (!mqtt.connected()) {
    reconnect();
  }

  mqtt.processPackets(10);
  mqtt.ping();

  Adafruit_MQTT_Subscribe* subscription;
  while ((subscription = mqtt.readSubscription(10))) {
    if (subscription == &voiceCommand) {
      String command = (char*)voiceCommand.lastread;
      Serial.print("Received command: ");
      Serial.println(command);
      controlDevices(command);
    }
  }

  if (FLAME_PIN == 1) {
   digitalWrite(buzzerPin, HIGH);
  } else {
    digitalWrite(buzzerPin, LOW);
  }

  if (millis() - lastMsg > interval) {
    lastMsg = millis();
    sendData();
  }
}

