import paho.mqtt.client as mqtt
from datetime import datetime
from pymongo import MongoClient
import json
from dotenv import load_dotenv
import os

load_dotenv()

broker = "io.adafruit.com"
port = 1883
adafruit_username = "ADA_USERNAME"
adafruit_key = "ADA_KEY"

mongo_client = MongoClient('MONGO_URI')
db = mongo_client['SmartHome']
sensor_collection = db['sensor']
device_collection = db['device']

sensor_topics = {
    "temperature": f"{adafruit_username}/feeds/temperature",
    "humidity": f"{adafruit_username}/feeds/humidity",
    "distance": f"{adafruit_username}/feeds/distance",
    "flameStatus": f"{adafruit_username}/feeds/flameStatus"
}

device_topics = {
    "fanStatus": f"{adafruit_username}/feeds/fanStatus",
    "doorStatus": f"{adafruit_username}/feeds/doorStatus",
    "buzzerStatus": f"{adafruit_username}/feeds/buzzerStatus",
    "ledStatus": f"{adafruit_username}/feeds/ledStatus"
}

all_topics = {**sensor_topics, **device_topics}

sensor_data = {key: None for key in sensor_topics}
device_data = {key: None for key in device_topics}


def save_sensor_data(topic, value, timestamp):
    try:
        value = float(value)
        sensor_doc = {
            "sensor_type": topic,
            "value": value,
            "timestamp": timestamp
        }
        sensor_collection.insert_one(sensor_doc)
        print(f"Saved sensor data: {topic} = {value}")
    except Exception as e:
        print(f"Error saving sensor data: {e}")


def save_device_state(topic, value, timestamp):
    try:
        value = bool(int(float(value)))
        device_doc = {
            "device_type": topic,
            "state": value,
            "timestamp": timestamp
        }
        device_collection.insert_one(device_doc)
        print(f"Saved device state: {topic} = {value}")
    except Exception as e:
        print(f"Error saving device state: {e}")


def on_message(client, userdata, message):
    try:
        topic = message.topic.split('/')[-1]
        payload = message.payload.decode("utf-8")
        timestamp = datetime.now()

        if topic in sensor_topics:
            sensor_data[topic] = payload
            save_sensor_data(topic, payload, timestamp)
        elif topic in device_topics:
            device_data[topic] = payload
            save_device_state(topic, payload, timestamp)

        print(f"\nTimestamp: {timestamp.strftime('%Y-%m-%d %H:%M:%S')}")
        print("Sensor Readings:")
        for key, value in sensor_data.items():
            print(f"{key}: {value}")
        print("\nDevice States:")
        for key, value in device_data.items():
            print(f"{key}: {value}")

    except Exception as e:
        print(f"Error processing message: {e}")


def on_connect(client, userdata, flags, rc):
    if rc == 0:
        print("Connected to MQTT broker")
        for topic in all_topics.values():
            client.subscribe(topic)
            print(f"Subscribed to {topic}")
    else:
        print(f"Failed to connect, return code {rc}")


def on_disconnect(client, userdata, rc):
    if rc != 0:
        print("Unexpected disconnection. Reconnecting...")
        client.reconnect()


def main():
    client = mqtt.Client()
    client.username_pw_set(adafruit_username, adafruit_key)
    client.on_connect = on_connect
    client.on_message = on_message
    client.on_disconnect = on_disconnect

    try:
        print("Connecting to MQTT broker...")
        client.connect(broker, port)

        client.loop_forever()
    except Exception as e:
        print(f"Connection error: {e}")
    finally:
        client.disconnect()
        mongo_client.close()


if __name__ == "__main__":
    main()