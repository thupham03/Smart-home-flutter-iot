import time
from datetime import datetime
from flask import Flask, request
import paho.mqtt.client as mqtt
from dotenv import load_dotenv
import os

load_dotenv()

broker = "io.adafruit.com"
port = 1883
adafruit_username = "ADA_USERNAME"
adafruit_key = "ADA_KEY"

app = Flask(__name__)

schedule_hour = None
schedule_minute = None
device_id = None

@app.route('/schedule', methods=['POST'])
def update_schedule():
    global schedule_hour, schedule_minute, device_id
    data = request.form
    schedule_hour = int(data['hour'])
    schedule_minute = int(data['minute'])
    device_id = data['device_id']
    
    print(f"Received schedule: Hour = {schedule_hour}, Minute = {schedule_minute}, Device ID = {device_id}")
    
    return 'Schedule updated', 200

def check_schedule():
    client = mqtt.Client()
    client.username_pw_set(adafruit_username, adafruit_key)
    client.connect(broker, port)
    client.loop_start() 

    while True:
        if schedule_hour is not None and schedule_minute is not None:
            now = datetime.now()
            if now.hour == schedule_hour and now.minute == schedule_minute:
                print(f"Scheduled time reached for device {device_id}!")
                if device_id == "fan_timer":
                    result = client.publish("thup/feeds/voice", "fan_on")
                elif device_id == "led_timer":
                    result = client.publish("thup/feeds/voice", "led_on")
                
                if result.rc == mqtt.MQTT_ERR_SUCCESS:
                    print("Message published successfully")
                else:
                    print(f"Failed to publish message: {result.rc}")
                break
        time.sleep(1)

if __name__ == '__main__':
    from threading import Thread
    schedule_thread = Thread(target=check_schedule)
    schedule_thread.start()
    app.run(host='0.0.0.0', port=8386)

