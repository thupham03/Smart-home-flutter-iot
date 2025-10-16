import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:smart_home_app/ui/services/mqtt_data_sensor.dart';

class StatusDevice extends StatefulWidget {
  const StatusDevice({super.key});

  @override
  _StatusDeviceState createState() => _StatusDeviceState();
}

class _StatusDeviceState extends State<StatusDevice> {
  String _temperature = '--';
  String _humidity = '--';
  String _doorStatus = '--';

  final List<double> _temperatureData = [];
  final List<double> _humidityData = [];
  final List<String> _doorStatusData = [];

  final MQTTService _mqttService = MQTTService();

  @override
  void initState() {
    super.initState();

    _mqttService.onDataReceived = (feed, value) {
      setState(() {
        switch (feed) {
          case 'temperature':
            final temp = double.parse(value);
            _temperature = temp.toStringAsFixed(1);
            _temperatureData.add(temp);
            break;
          case 'humidity':
            final hum = double.parse(value);
            _humidity = hum.toStringAsFixed(1);
            _humidityData.add(hum);
            break;
          case 'doorStatus':
            _doorStatus = value == "1" ? "Mở" : "Đóng";
            _doorStatusData.add(_doorStatus);
            break;
        }
      });
    };

    // Kết nối MQTT
    _mqttService.connect();
  }

  @override
  void dispose() {
    _mqttService.disconnect();
    super.dispose();
  }

  // Hiển thị biểu đồ line chart
  void _showChartBottomSheet(
      BuildContext context, String title, List<double> data, Color lineColor) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16.0),
          height: 400,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(show: true),
                    titlesData: FlTitlesData(
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 1,
                          getTitlesWidget: (value, meta) => Text(
                            value.toInt().toString(),
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) => Text(
                            value.toString(),
                            style: const TextStyle(fontSize: 10),
                          ),
                        ),
                      ),
                    ),
                    borderData: FlBorderData(show: true),
                    lineBarsData: [
                      LineChartBarData(
                        spots: List.generate(data.length,
                            (index) => FlSpot(index.toDouble(), data[index])),
                        isCurved: true,
                        color: lineColor,
                        dotData: FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: lineColor.withOpacity(0.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Hiển thị trạng thái cửa trong danh sách
  void _showDoorStatusList(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(16.0),
          height: 300,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Trạng thái cửa",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: _doorStatusData.length,
                  itemBuilder: (context, index) {
                    return ListTile(
                      title: Text(_doorStatusData[index]),
                      leading: Icon(
                        _doorStatusData[index] == "Mở"
                            ? Icons.sensor_door
                            : Icons.lock,
                        color: _doorStatusData[index] == "Mở"
                            ? Colors.green
                            : Colors.red,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 30.0, bottom: 30.0),
      margin: const EdgeInsets.all(10.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF7FF),
        borderRadius: BorderRadius.circular(30),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1A000000),
            offset: Offset(0, 2),
            blurRadius: 10,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: GestureDetector(
              onTap: () => _showChartBottomSheet(
                  context, "Nhiệt độ", _temperatureData, Colors.orange),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.device_thermostat,
                      size: 40, color: Colors.orange),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Nhiệt độ",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        '$_temperature°C',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Flexible(
            child: GestureDetector(
              onTap: () => _showChartBottomSheet(
                  context, "Độ ẩm", _humidityData, Colors.blue),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.water_drop, size: 40, color: Colors.blue),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Độ ẩm",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        '$_humidity%',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Flexible(
            child: GestureDetector(
              onTap: () => _showDoorStatusList(context),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.sensor_door,
                    size: 40,
                    color: _doorStatus == "Mở" ? Colors.green : Colors.red,
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Cửa",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                      Text(
                        _doorStatus,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color:
                              _doorStatus == "Mở" ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
