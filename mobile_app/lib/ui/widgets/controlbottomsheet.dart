import 'package:flutter/material.dart';

class ControlBottomSheet extends StatefulWidget {
  final String title;
  final bool isFan;
  final String currentMode;
  final bool currentStatus;

  const ControlBottomSheet({
    Key? key,
    required this.title,
    required this.isFan,
    required this.currentMode,
    required this.currentStatus,
  }) : super(key: key);

  @override
  State<ControlBottomSheet> createState() => _ControlBottomSheetState();
}

class _ControlBottomSheetState extends State<ControlBottomSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedMode = "Thủ công"; // Chế độ hiện tại (mặc định là Thủ công)
  bool _manualSwitch = false;
  TimeOfDay? _scheduleTime;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_handleTabSelection);
    _selectedMode = widget.currentMode;
    _manualSwitch = widget.currentStatus;
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabSelection);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabSelection() {
    setState(() {
      switch (_tabController.index) {
        case 0:
          _selectedMode = "Thủ công";
          break;
        case 1:
          _selectedMode = "Hẹn giờ";
          break;
      }
    });
  }

  void _saveSettings() {
    if (_selectedMode == "Hẹn giờ" && _scheduleTime == null) {
      // Show an error if schedule time is not set
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Vui lòng chọn thời gian hẹn giờ")),
      );
      return;
    }
    Navigator.pop(context, {
      'mode': _selectedMode,
      'status': _manualSwitch,
      'scheduleTime': _scheduleTime,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.6,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            offset: Offset(0, -2),
            blurRadius: 10,
            spreadRadius: 0,
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            "Cài đặt cho ${widget.title}",
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
          ),
          const SizedBox(height: 10),
          TabBar(
            controller: _tabController,
            labelColor: Colors.blue,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.blue,
            tabs: const [
              Tab(text: "Thủ công"),
              Tab(text: "Hẹn giờ"),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildManualTab(),
                _buildScheduleTab(),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[300],
                  foregroundColor: Colors.black,
                ),
                child: const Text("Trở lại"),
              ),
              ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: const Text("Lưu"),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildManualTab() {
    return Column(
      children: [
        const SizedBox(height: 10),
        Text("Chế độ hiện tại: $_selectedMode",
            style: const TextStyle(fontSize: 16, color: Colors.black)),
        const SizedBox(height: 10),
        SwitchListTile(
          title: const Text("Bật/Tắt thiết bị thủ công",
              style: TextStyle(fontSize: 16, color: Colors.black)),
          value: _manualSwitch,
          activeColor: Colors.green,
          onChanged: (value) {
            if (_selectedMode == "Thủ công") {
              setState(() {
                _manualSwitch = value;
              });
            }
          },
        ),
      ],
    );
  }

  Widget _buildScheduleTab() {
    return Column(
      children: [
        const SizedBox(height: 10),
        Text("Chế độ hiện tại: $_selectedMode",
            style: const TextStyle(fontSize: 16, color: Colors.black)),
        const SizedBox(height: 10),
        ElevatedButton(
          onPressed: _selectedMode == "Hẹn giờ"
              ? () async {
                  final pickedTime = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.now(),
                  );
                  if (pickedTime != null) {
                    setState(() {
                      _scheduleTime = pickedTime;
                    });
                  }
                }
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
          child: const Text("Chọn thời gian"),
        ),
        const SizedBox(height: 10),
        if (_scheduleTime != null)
          Text("Thời gian đã chọn: ${_scheduleTime!.format(context)}",
              style: const TextStyle(fontSize: 16, color: Colors.black)),
      ],
    );
  }
}
