# 🤖 Smart Home Application (IoT + AI)

Ứng dụng **Smart Home IoT** cho phép người dùng **theo dõi và điều khiển thiết bị nhà thông minh** thông qua **ứng dụng Flutter**,  
tích hợp **AI, IoT, nhận diện khuôn mặt và điều khiển bằng giọng nói**.

---

## 🧠 Chức năng chính
- Theo dõi **nhiệt độ, độ ẩm, ánh sáng, lửa, khoảng cách** theo thời gian thực  
- Điều khiển **đèn, quạt, cửa, còi báo động** qua app hoặc **giọng nói tự nhiên (Gemini + Dialogflow)**  
- Đặt **lịch hẹn giờ tự động** bật/tắt thiết bị  
- Nhận **email cảnh báo** khi phát hiện nhiệt độ cao hoặc nguy cơ cháy nổ  
- **Đăng nhập an toàn** bằng Firebase Authentication  
- Dữ liệu được lưu trong **MongoDB & Firebase**

---

## 🔗 Giao tiếp trong hệ thống

| Phương thức | Vai trò |
|--------------|----------|
| **MQTT (Adafruit IO)** | Giao tiếp giữa ESP32 ↔ Flask Server ↔ Flutter App. Dùng để truyền dữ liệu cảm biến và điều khiển thiết bị. |
| **Firebase Auth** | Xác thực và quản lý tài khoản người dùng. |

---

## 🔌 Các cảm biến & mô-đun sử dụng

| Thành phần | Mô tả | Ứng dụng |
|-------------|--------|-----------|
| **DHT11** | Đo nhiệt độ & độ ẩm | Giám sát môi trường, điều khiển quạt/làm mát |
| **Cảm biến siêu âm (Ultrasonic)** | Đo khoảng cách & phát hiện chuyển động | Bật/tắt đèn tự động |
| **Cảm biến lửa (Flame)** | Phát hiện ngọn lửa / nhiệt độ cao | Cảnh báo cháy, kích hoạt còi báo động |
| **Cảm biến ánh sáng (LDR)** | Đo độ sáng môi trường | Tự động điều khiển đèn |
| **Servo Motor** | Điều khiển cửa thông minh | Mở/đóng cửa qua lệnh hoặc nhận diện khuôn mặt |
| **Relay Module** | Điều khiển nguồn thiết bị điện | Bật/tắt quạt, đèn |
| **Buzzer** | Còi báo hiệu | Phát âm thanh cảnh báo |
| **LED Module** | Đèn chiếu sáng / hiển thị trạng thái | Hiển thị hoạt động hệ thống |

---

## 🧩 Tích hợp AI và Backend

### 🧍 ESP32-CAM + FOMO Model (Face Recognition)
- Mô hình FOMO được huấn luyện và triển khai như **thư viện Arduino** để nhận diện khuôn mặt.  
- Dùng trong **kịch bản mở cửa thông minh** (Servo mở khi nhận diện khuôn mặt hợp lệ).

### 💬 Gemini + Dialogflow (AI Chatbot & Voice Control)
- Hỗ trợ người dùng điều khiển bằng giọng nói tự nhiên.  
  Ví dụ: _“Bật đèn phòng khách”_, _“Tắt quạt đi”_.  
- Dữ liệu giọng nói được gửi tới **Flask Backend** để xử lý và trả về lệnh MQTT điều khiển thiết bị.

---

## ⚙️ Python Flask Backend
- Xử lý luồng dữ liệu cảm biến qua **MQTT (Adafruit IO)**  
- Gửi lệnh điều khiển từ app đến thiết bị IoT  
- Lưu dữ liệu cảm biến vào **MongoDB**  
- Gửi **cảnh báo email** tự động khi phát hiện bất thường (ví dụ nhiệt độ vượt ngưỡng)

---

## 🔐 Firebase
- Quản lý người dùng và xác thực đăng nhập  
- Lưu trữ thông tin tài khoản an toàn  

---

## 🔄 Luồng hoạt động hệ thống

![System Diagram](https://github.com/user-attachments/assets/c023407f-0150-4e03-be2d-28387026c55d)

---

### 📦 Tóm tắt công nghệ
| Thành phần | Công nghệ |
|-------------|------------|
| **App di động** | Flutter (Dart) |
| **Máy chủ xử lý** | Python Flask |
| **Cơ sở dữ liệu** | MongoDB, Firebase |
| **Giao tiếp IoT** | MQTT (Adafruit IO) |
| **AI / NLP** | Dialogflow, Gemini API |
| **Nhận diện khuôn mặt** | ESP32-CAM + FOMO Model |

---
