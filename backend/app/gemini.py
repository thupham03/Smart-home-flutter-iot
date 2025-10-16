from flask import Flask, request, jsonify
import google.generativeai as genai
from datetime import datetime
import json
from flask_cors import CORS
from Adafruit_IO import Client, Feed, RequestError
import time
import logging
import smtplib
import imaplib
import email
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from datetime import datetime, timedelta
from dotenv import load_dotenv
import os

load_dotenv()


logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('app.log', encoding='utf-8'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

app = Flask(__name__)
CORS(app)

GEMINI_API_KEY = "GEMINI_API_KEY"
genai.configure(api_key=GEMINI_API_KEY)

generation_config = {
    "temperature": 0.9,
    "top_p": 0.95,
    "top_k": 40,
    "max_output_tokens": 8192,
}

model = genai.GenerativeModel(
    model_name="gemini-1.5-flash",
    generation_config=generation_config,
    system_instruction="""Bạn là trợ lý ảo thông minh điều khiển nhà thông minh.
    Khi người dùng yêu cầu điều khiển thiết bị, hãy trả về JSON với format:
    - Bật/tắt đèn: {"light": "on"} hoặc {"light": "off"}
    - Bật/tắt quạt: {"fan": "on"} hoặc {"fan": "off"} 
    Với các câu hỏi khác, trả lời thân thiện và tự nhiên."""
)

chat_session = model.start_chat(
      history=[
    {
      "role": "user",
      "parts": [
        "tôi muốn bật đèn lên",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"light\": \"on\"}",
      ],
    },
    {
      "role": "user",
      "parts": [
        "tôi muốn tắt quạt",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"fan\": \"off\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "tôi muốn dừng quạt lại",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"fan\": \"off\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "trời nóng quá phải làm sao",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"fan\": \"on\"}",
      ],
    },
    {
      "role": "user",
      "parts": [
        "trời lạnh quá phải làm sao",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"fan\": \"off\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "Nóng quá, bật quạt đi!",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"fan\": \"on\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "Ở đây oi bức quá, làm gì đi.",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"fan\": \"on\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "Làm ơn bật quạt giúp tôi.",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"fan\": \"on\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "Cảm giác như cái lò, bật quạt đi.",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"fan\": \"on\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "Đèn đâu? Bật lên!",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"light\": \"on\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "Tôi không thấy gì, bật đèn đi.",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"light\": \"on\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "trời tối quá phải làm sao",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"light\": \"on\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "Đèn không cần nữa, tắt đi.",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"light\": \"off\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "Đèn sáng quá, tắt đi.",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"light\": \"off\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "Không cần quạt nữa.",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"fan\": \"off\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "Còi ồn quá, tắt đi.",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"light\": \"on\"}\n",
      ],
    },
    {
      "role": "user",
      "parts": [
        "lạnh quá phải làm sao",
      ],
    },
    {
      "role": "model",
      "parts": [
        "{\"fan\": \"off\"}\n",
      ],
    },
  ]
)

ADAFRUIT_IO_USERNAME = "ADA_USERNAME"
ADAFRUIT_IO_KEY = "ADA_KEY"

aio = Client(ADAFRUIT_IO_USERNAME, ADAFRUIT_IO_KEY)

FEEDS = {
    'temperature': 'temperature',
    'humidity': 'humidity',
    'distance': 'distance', 
    'flame_status': 'flamestatus',
    'fan_status': 'fanstatus',
    'door_status': 'doorstatus',
    'led_status': 'ledstatus',
    'voice': 'voice',
    'command_response': 'commandresponse'
}

sensor_data = {
    "temperature": None,
    "humidity": None,
    "distance": None,
    "flame_status": None,
    "fan_status": None,
    "door_status": None,
    "led_status": None,
    "last_update": None
}

class EmailMonitor:
    def __init__(self):
        self.sender_email = "EMAIL_SENDER"
        self.sender_password = "EMAIL_PASSWORD"
        self.receiver_email = "EMAIL_RECEIVER"
        
        self.last_alert_time = None
        self.temperature_threshold = 40.0
        self.alert_cooldown = 120  

    def send_alert(self, temperature):
        """Gửi email cảnh báo nhiệt độ"""
        if temperature <= self.temperature_threshold:
            return

        current_time = datetime.now()
        
        if self.last_alert_time:
            time_since_last_alert = (current_time - self.last_alert_time).total_seconds()
            if time_since_last_alert < self.alert_cooldown:
                return

        msg = MIMEMultipart()
        msg['From'] = self.sender_email
        msg['To'] = self.receiver_email
        msg['Subject'] = "Cảnh báo nhiệt độ cao!"

        body = f"""Cảnh báo! 
        
Nhiệt độ hiện tại là {temperature}°C, vượt quá ngưỡng an toàn ({self.temperature_threshold}°C).

Đây là email tự động, vui lòng không phản hồi."""

        msg.attach(MIMEText(body, 'plain', 'utf-8'))

        try:
            with smtplib.SMTP('smtp.gmail.com', 587) as server:
                server.starttls()
                server.login(self.sender_email, self.sender_password)
                server.send_message(msg)
                self.last_alert_time = current_time
                print(f"Đã gửi cảnh báo. Nhiệt độ: {temperature}°C")
                
        except Exception as e:
            print(f"Lỗi khi gửi email: {e}")

email_monitor = EmailMonitor()

def send_command(command):
    """Gửi lệnh đến Adafruit IO"""
    try:
        aio.send_data(FEEDS['voice'], command)
        logger.info(f"Sent command: {command}")
        
        if "on" in command:
            return True, f"Đã bật {command.split('_')[0]}"
        elif "off" in command:
            return True, f"Đã tắt {command.split('_')[0]}"
        elif "open" in command:
            return True, "Đã mở cửa"
        elif "close" in command:
            return True, "Đã đóng cửa"
        return True, "Đã gửi lệnh thành công"
        
    except Exception as e:
        logger.error(f"Error sending command: {e}")
        return False, f"Lỗi khi gửi lệnh: {str(e)}"

def get_sensor_value(feed_key, retries=3):
    """Lấy giá trị từ feed Adafruit IO với retry"""
    for attempt in range(retries):
        try:
            data = aio.receive(FEEDS[feed_key])
            value = data.value
            return validate_sensor_data(feed_key, value)
        except Exception as e:
            if attempt == retries - 1:
                logger.error(f"Error getting {feed_key} after {retries} attempts: {e}")
                return None
            time.sleep(1)
    return None

def validate_sensor_data(key, value):
    """Kiểm tra tính hợp lệ của dữ liệu sensor"""
    try:
        if key in ['temperature', 'humidity']:
            value = float(value)
            if value < -50 or value > 100:
                return None
        elif key == 'distance':
            value = float(value)
            if value < 0 or value > 400:
                return None
        return value
    except ValueError:
        return None

def update_sensor_data():
    """Cập nhật dữ liệu từ tất cả các sensor"""
    try:
        for key in sensor_data.keys():
            if key != 'last_update':
                value = get_sensor_value(key)
                if value is not None:
                    if key in ['temperature', 'humidity', 'distance']:
                        sensor_data[key] = float(value)
                        # Kiểm tra nhiệt độ và gửi email nếu cần
                        if key == 'temperature':
                            email_monitor.send_alert(float(value))
                    else:
                        sensor_data[key] = value == '1' or value.lower() == 'true'
        
        sensor_data['last_update'] = datetime.now().strftime("%H:%M:%S %d/%m/%Y")
        return True
    except Exception as e:
        logger.error(f"Error updating sensor data: {e}")
        return False

def _startTemperatureMonitoring():
    """Hàm giám sát nhiệt độ và gửi cảnh báo"""
    while True:
        try:
            update_sensor_data()
            current_temp = sensor_data.get('temperature')
            
            if current_temp is not None and current_temp > email_monitor.temperature_threshold:
                email_monitor.send_alert(current_temp)
            
            time.sleep(30)  # Kiểm tra mỗi 30 giây
            
        except Exception as e:
            print(f"Lỗi trong quá trình giám sát: {e}")
            time.sleep(30)



@app.route('/chat', methods=['POST'])
def chat():
    """API endpoint cho chat"""
    try:
        data = request.json
        if not data or 'message' not in data:
            return jsonify({'error': 'No message provided'}), 400
            
        question = data.get('message', '').lower()
        if not question:
            return jsonify({'error': 'Empty message'}), 400

        # Xử lý các câu hỏi về sensor
        if "nhiệt độ" in question:
            update_sensor_data()
            return jsonify({'reply': f"Nhiệt độ hiện tại là {sensor_data['temperature']}°C"})
            
        elif "độ ẩm" in question:
            update_sensor_data() 
            return jsonify({'reply': f"Độ ẩm hiện tại là {sensor_data['humidity']}%"})
            
        elif "khoảng cách" in question:
            update_sensor_data()
            return jsonify({'reply': f"Khoảng cách hiện tại là {sensor_data['distance']}cm"})
            
        elif "trạng thái" in question or "tổng quan" in question or "thống kê" in question:
            update_sensor_data()
            status_message = "📊 THỐNG KÊ TỔNG QUAN:\n\n"
            status_message += f"• Nhiệt độ: {sensor_data['temperature']}°C\n"
            status_message += f"• Độ ẩm: {sensor_data['humidity']}%\n"
            status_message += f"• Khoảng cách: {sensor_data['distance']}cm\n"
            status_message += f"• Phát hiện lửa: {'Có' if sensor_data['flame_status'] else 'Không'}\n"
            status_message += f"• Quạt: {'Đang bật' if sensor_data['fan_status'] else 'Đang tắt'}\n"
            status_message += f"• Cửa: {'Đang mở' if sensor_data['door_status'] else 'Đang đóng'}\n"
            status_message += f"• Đèn: {'Đang bật' if sensor_data['led_status'] else 'Đang tắt'}\n"
            status_message += f"\nCập nhật lúc: {sensor_data['last_update']}"
            return jsonify({'reply': status_message})

        # Xử lý truy vấn trạng thái thiết bị
        elif "trạng thái đèn" in question:
            update_sensor_data()
            status = "đang bật" if sensor_data['led_status'] else "đang tắt"
            return jsonify({'reply': f"Đèn hiện tại {status}"})
            
        elif "trạng thái quạt" in question:
            update_sensor_data()
            status = "đang bật" if sensor_data['fan_status'] else "đang tắt" 
            return jsonify({'reply': f"Quạt hiện tại {status}"})
            
        elif "phát hiện lửa" in question:
            update_sensor_data()
            status = "đang phát hiện lửa" if sensor_data['flame_status'] else "không phát hiện lửa"
            return jsonify({'reply': f"Cảm biến lửa hiện tại {status}"})

        # Sử dụng Gemini cho điều khiển thiết bị và chat
        response = chat_session.send_message(question)
        
        # Kiểm tra xem response có phải là lệnh điều khiển không
        try:
            command_data = json.loads(response.text.strip())
            
            if "light" in command_data:
                command = "led_on" if command_data["light"] == "on" else "led_off"
                success, msg = send_command(command)
                if not success:
                    return jsonify({'reply': f"Lỗi khi điều khiển đèn: {msg}"})
                return jsonify({'reply': msg})
                
            elif "fan" in command_data:
                command = "fan_on" if command_data["fan"] == "on" else "fan_off"
                success, msg = send_command(command)
                if not success:
                    return jsonify({'reply': f"Lỗi khi điều khiển quạt: {msg}"})
                return jsonify({'reply': msg})
                
        except json.JSONDecodeError:
            # Nếu không phải JSON hợp lệ, trả về response gốc
            return jsonify({'reply': response.text})
            
    except Exception as e:
        logger.error(f"Error in chat endpoint: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/sensor-data', methods=['GET'])
def get_sensor_data():
    """API endpoint để lấy dữ liệu sensor"""
    try:
        update_sensor_data()
        return jsonify(sensor_data)
    except Exception as e:
        logger.error(f"Error getting sensor data: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/door', methods=['POST'])
def control_door():
    """API endpoint điều khiển cửa"""
    try:
        data = request.json
        action = data.get('action')
        if action not in ['open', 'close']:
            return jsonify({'error': 'Invalid action'}), 400
            
        command = f"door_{action}"
        success, msg = send_command(command)
        return jsonify({'message': msg})
    except Exception as e:
        logger.error(f"Error controlling door: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/reset', methods=['POST'])
def reset_devices():
    """API endpoint reset tất cả thiết bị về trạng thái mặc định"""
    try:
        # Tắt tất cả thiết bị
        commands = ["led_off", "fan_off", "door_close"]
        messages = []
        for cmd in commands:
            success, msg = send_command(cmd)
            messages.append(msg)
        
        return jsonify({
            'message': 'Đã reset tất cả thiết bị',
            'details': messages
        })
    except Exception as e:
        logger.error(f"Error resetting devices: {e}")
        return jsonify({'error': str(e)}), 500

@app.route('/health', methods=['GET'])
def health_check():
    """API endpoint kiểm tra trạng thái hệ thống"""
    try:
        aio.receive(FEEDS['temperature'])
        return jsonify({
            'status': 'healthy',
            'adafruit_io': 'connected'
        })
    except Exception as e:
        return jsonify({
            'status': 'unhealthy',
            'error': str(e)
        }), 503

if __name__ == '__main__':
    logger.info("Starting server...")
    
    import threading
    temp_monitor_thread = threading.Thread(target=_startTemperatureMonitoring)
    temp_monitor_thread.daemon = True
    temp_monitor_thread.start()
    
    app.run(host='0.0.0.0', port=5000, debug=True)