from flask import Flask, request, jsonify
from google.cloud import dialogflow
import os
import uuid
import paho.mqtt.client as mqtt
import time
from dotenv import load_dotenv
import os

load_dotenv()

# MQTT Config
broker = "BROKER"
port = 1883
adafruit_username = "ADA_USERNAME"
adafruit_key = "ADA_KEY"
mqtt_topic = "thup/feeds/voice"

# Flask app
app = Flask(__name__)

# Google Dialogflow setup
service_account_key_path = "DIALOGFLOW_KEY_PATH"
os.environ["GOOGLE_APPLICATION_CREDENTIALS"] = service_account_key_path

# MQTT callbacks
def on_connect(client, userdata, flags, rc):
    if rc == 0:
        print("Connected to Adafruit IO with result code " + str(rc))
    else:
        print(f"Failed to connect to Adafruit IO, return code {rc}")

def on_publish(client, userdata, mid):
    print(f"Message {mid} published successfully")

def on_disconnect(client, userdata, rc):
    print(f"Disconnected with result code {rc}")
    if rc != 0:
        print("Unexpected disconnection. Attempting to reconnect...")
        try_reconnect()

def try_reconnect():
    try:
        mqtt_client.reconnect()
    except:
        print("Reconnection failed, will retry in 5 seconds")
        time.sleep(5)
        try_reconnect()

mqtt_client = mqtt.Client(client_id=f'python-mqtt-{uuid.uuid4()}')
mqtt_client.on_connect = on_connect
mqtt_client.on_publish = on_publish
mqtt_client.on_disconnect = on_disconnect
mqtt_client.username_pw_set(adafruit_username, adafruit_key)

try:
    mqtt_client.connect(broker, port, keepalive=60)
    mqtt_client.loop_start()  
except Exception as e:
    print(f"Failed to connect to Adafruit IO: {e}")

def detect_intent_texts(project_id, session_id, text, language_code="vi"):
    try:
        session_client = dialogflow.SessionsClient()
        session = session_client.session_path(project_id, session_id)
        
        text_input = dialogflow.TextInput(text=text, language_code=language_code)
        query_input = dialogflow.QueryInput(text=text_input)
        
        response = session_client.detect_intent(
            request={"session": session, "query_input": query_input}
        )
        
        intent = response.query_result.intent.display_name
        parameters = dict(response.query_result.parameters)
        fulfillment_text = response.query_result.fulfillment_text
        
        return {
            "intent": intent,
            "parameters": parameters,
            "fulfillment_text": fulfillment_text
        }
    except Exception as e:
        print(f"Error in detect_intent_texts: {e}")
        return None

def publish_mqtt_message(topic, message):
    try:
        if not mqtt_client.is_connected():
            print("MQTT client not connected. Attempting to reconnect...")
            try_reconnect()
        
        result = mqtt_client.publish(topic, message, qos=1)
        result.wait_for_publish()
        
        if result.is_published():
            print(f"Published message '{message}' to topic '{topic}' successfully")
            return True
        else:
            print(f"Failed to publish message '{message}' to topic '{topic}'")
            return False
    except Exception as e:
        print(f"Error publishing message: {e}")
        return False

@app.route('/process_text', methods=['POST'])
def process_text():
    try:
        data = request.get_json()
        if not data or 'text' not in data:
            return jsonify({"error": "No text provided"}), 400
        
        text = data.get("text", "")
        print(f"Received text: {text}")
        
        session_id = str(uuid.uuid4())
        project_id = "newagent-9nik"
        
        response = detect_intent_texts(project_id, session_id, text)
        if not response:
            return jsonify({"error": "Failed to process text with Dialogflow"}), 500
        
        intent = response["intent"]
        print(f"Detected intent: {intent}")
        fulfillment_text = response["fulfillment_text"]
        print(f"Text Response: {fulfillment_text}")
        
        if publish_mqtt_message(mqtt_topic, intent):
            return jsonify({
                "status": "success",
                "intent": intent,
                "parameters": response["parameters"],
                "fulfillment_text": response["fulfillment_text"]
            })
        else:
            return jsonify({"error": "Failed to publish message to Adafruit IO"}), 500
            
    except Exception as e:
        print(f"Error processing request: {e}")
        return jsonify({"error": str(e)}), 500

if __name__ == '__main__':
    app.run(host="0.0.0.0", port=5000, debug=True)