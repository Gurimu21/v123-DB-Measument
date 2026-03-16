import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:v1/ftchart_option.dart';
import 'package:v1/newwidgets/duration_option.dart';
import 'package:v1/screens/homepage.dart';
import 'package:v1/utils/my_function.dart';
import 'package:v1/widgets/aggegate_widget.dart';
import 'package:v1/widgets/card_widget.dart';
import 'package:v1/widgets/card_widget_notitle.dart';

enum ButtonState { start, stop, reset }

enum DeviceState { running, stopped, error }

// หน้าหลักของโปรแกรม
class BLEControlScreen extends StatefulWidget {
  final BluetoothDevice device;

  const BLEControlScreen({Key? key, required this.device}) : super(key: key);

  @override
  _BLEControlScreenState createState() => _BLEControlScreenState();
}

class _BLEControlScreenState extends State<BLEControlScreen> {
  BluetoothCharacteristic? writeCharacteristic;
  BluetoothCharacteristic? notifyCharacteristic;
  StreamSubscription<List<int>>? _notificationSubscription;

  String fsrValue = "0.0";
  String batteryLevel = "N/A";
  var deviceState = DeviceState.stopped;
  //------------------------------------------------------
  // Pa = 105.07*FSRVal -6289.02  ใช้คำนวณค่า Pa, ...mmHg
  double aX1 = 105.07, bX = -6289.02;
  // Pa = 20.76*FSRVal   ใช้คำนวณค่า Pa กรณีค่า FSR ต่ำว่า 75
  double aX0 = 20.76;
  //-------------------------------------------------------
  // Variable about Timer
  // int _totalTimeInSeconds = 0;
  int _timerCounter = 0; // counter
  int _previousTimerCounter = 0; // previous counter
  Timer? _timer;
  // Variable to store main duration
  /*List<String> mainUnits = ['Pa', 'mmHg', 'N/m^2'];
  List<double> factor = [1.0, 0.00750062, 1.0];
  int mainUnitSelectIndex = 0;
  */
  List<int> durations = [30, 60, 90, 120];
  late int mainDuration;
  // List to store FSR values
  //------------------------------------------------------
  List<int> fsrValues = []; // List to store FSR values
  List<double> aggregateValues = [];
  //------------------------------------------------------

  @override
  void initState() {
    super.initState();
    mainDuration = durations.first; // นำค่าแรกออกมา
    _timerCounter = mainDuration;
    // _totalTimeInSeconds = mainDuration;
    _initializeDevice();
    // getBattValue();
    _setupExitListener();
    _checkInitialBatteryLevel();
  }

  void _setupExitListener() {
    // Add a listener to intercept the back button press
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ModalRoute.of(context)?.addScopedWillPopCallback(() async {
        return await _showExitConfirmationDialog();
      });
    });
  }

  Future<bool> _showExitConfirmationDialog() async {
    return await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text("คุณกำลังจะออกจากหน้านี้"),
              content: const Text("คุณต้องการออกหรือไม่?"),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('ไม่ใช่'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: const Text('ใช่'),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  Future<void> _initializeDevice() async {
    var services = await widget.device.discoverServices();
    for (var service in services) {
      for (var characteristic in service.characteristics) {
        if (characteristic.properties.write) {
          writeCharacteristic = characteristic;
        }
        if (characteristic.properties.notify) {
          notifyCharacteristic = characteristic;
          await notifyCharacteristic!.setNotifyValue(true);
          _notificationSubscription =
              notifyCharacteristic!.value.listen((value) {
            final receivedData = utf8.decode(value);

            if (receivedData.startsWith("Battery:")) {
              setState(() {
                batteryLevel =
                    receivedData.replaceFirst("Battery:", "").split('%')[0];
                batteryLevel = double.parse(batteryLevel)
                    .toStringAsFixed(0); // Remove decimal places
              });
            } else {
              setState(() {
                fsrValue = receivedData;
                // Parse FSR value to int and add it to the list
                final intValue = int.tryParse(receivedData);
                if (intValue != null) {
                  fsrValues.add(intValue); // Add the parsed value to the list
                  // print('add $intValue');
                }
              });
            }
          });
        }
      }
    }
    await _getBatteryLevel(); // Send the "batt" command to check battery level
  }

  Future<void> _checkInitialBatteryLevel() async {
    await _getBatteryLevel();
    if ((int.tryParse(batteryLevel.replaceAll("⚡", "")) ?? 100) <= 10) {
      _showLowBatteryDialog();
    }
  }

  Future<void> _getBatteryLevel() async {
    await _sendCommand("batt");
    if ((int.tryParse(batteryLevel.replaceAll("⚡", "")) ?? 100) <= 10) {
      _showLowBatteryDialog();
    }
  }

  void _showLowBatteryDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("แบตเตอรี่ต่ำ"),
          content: Text("แบตเตอรี่เหลือ $batteryLevel% กรุณาชาร์จแบต"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );

    if (batteryLevel == "0") {
      _startCountdownAndDisconnect();
    }
  }

  void _startCountdownAndDisconnect() {
    int countdown = 10;
    Timer.periodic(Duration(seconds: 1), (Timer timer) async {
      if (countdown > 0) {
        setState(() {
          countdown--;
        });
      } else {
        timer.cancel();
        await _disconnectDevice();
        Navigator.of(context).pop();
      }
    });
  }

  // Function to send a command
  Future<void> _sendCommand(String command) async {
    if (writeCharacteristic != null) {
      await writeCharacteristic!.write(utf8.encode(command));
    }
  }

  /*void getUnitIndex(int index) {
    setState(() {
      mainUnitSelectIndex = index;
    });
  }
*/
  void setDuration(int duration) {
    setState(() {
      mainDuration = duration;
      _timerCounter = duration;
    });
  }

  String get formattedTime {
    int minutes = _timerCounter ~/ 60;
    int seconds = _timerCounter % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  void _startTimer() async {
    try {
      await _getBatteryLevel();
      if ((int.tryParse(batteryLevel.replaceAll("⚡", "")) ?? 100) <= 10) {
        return; // Exit early if battery is low to avoid duplicate dialogs
      }

      _previousTimerCounter = _timerCounter;
      deviceState = DeviceState.running;
      setState(() {
        _timerCounter = mainDuration;
      });

      // Start the timer
      _timer?.cancel();
      const oneSec = Duration(seconds: 1);
      _timer = Timer.periodic(oneSec, (Timer timer) async {
        if (_timerCounter > 1) {
          setState(() {
            _timerCounter--;
          });
        } else {
          _stopTimer();
          _showTimeUpSnackBar();
        }
      });
    } catch (e) {
      _showInvalidInputDialog();
    }
  }

  void _showInvalidInputDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("มีบางอย่างผิดพลาด!"),
          content: const Text("โปรดตรวจสอบ"),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  void _stopTimer() async {
    await _sendCommand("stop");
    deviceState = DeviceState.stopped;
    _timer?.cancel();
    setState(() {
      _timerCounter = 0;
    });
    _timerCounter = _previousTimerCounter; // anan
    aggregateValues = aggregateFx(data: fsrValues);
  }

  void _showTimeUpSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          "หมดเวลา...",
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
        backgroundColor: Colors.blueAccent,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16), // Adds some spacing
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12)), // Rounded corners
        duration: const Duration(seconds: 4), // Automatically disappears
        action: SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () {
            // Handle SnackBar action if needed
          },
        ),
      ),
    );
  }

  Future<void> _disconnectDevice() async {
    await widget.device.disconnect();
  }

  @override
  void dispose() {
    _sendCommand("stop");
    _notificationSubscription?.cancel();
    fsrValue = "N/A";
    batteryLevel = "N/A";
    deviceState = DeviceState.stopped;
    _disconnectDevice();
    super.dispose();
  }

  Widget updateAggregateValues() {
    return AggregateWidget(aggregateValues: aggregateValues);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("[อุปกรณ์: ${widget.device.platformName}]"),
        backgroundColor: Colors.grey.shade200,
        foregroundColor: const Color.fromARGB(255, 41, 2, 90),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () async {
            bool shouldExit = await _showExitConfirmationDialog();
            if (shouldExit) {
              await _disconnectDevice();
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CardWidgetNoTitle(
                title: "Baby Suction Tracker", color: Colors.lightBlue),
            // const SizedBox(height: 10),
            aggregateValues.length == 0
                ? CardWidget(title: 'ยังไม่มีข้อมูล', color: Colors.red)
                // : AggregateWidget(aggregateValues: aggregateValues),
                : updateAggregateValues(),
            // ** เลือกส่งข้อมูลไปแสดง anan**

            const SizedBox(height: 5),
            durationOption(durations, mainDuration, setDuration), //ok

            // fsrValue == "0.0"
            //     ? const CircularProgressIndicator()
            //     : progrseIndicator(double.parse(fsrValue)),
            SizedBox(height: 5),
            Container(
              margin: const EdgeInsets.fromLTRB(40, 0, 40, 0.0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.purple, width: 1.5),
                borderRadius: BorderRadius.circular(15.0),
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.3),
                    spreadRadius: 2,
                    blurRadius: 6,
                    offset: const Offset(0, 4), // Adjusts shadow position
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    "Battery Level",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),
                  Text(
                    "$batteryLevel%",
                    style: TextStyle(
                      fontSize: 22,
                      color: batteryLevel.contains("⚡")
                          ? Colors.green
                          : (int.tryParse(batteryLevel.replaceAll("⚡", "")) ??
                                      100) <=
                                  10
                              ? Colors.red
                              : Colors.blue,
                    ),
                  ),
                  SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _getBatteryLevel,
                    child: Text("ตรวจสอบแบตเตอรี่"),
                  ),
                ],
              ),
            ), // Display battery level
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.only(left: 40.0),
              alignment: Alignment.topLeft,
              child: Text(
                  "${deviceState == DeviceState.running ? "กำลังอ่าน !  [ ${formattedTime} ] FSR: $fsrValue" : "กดปุ่ม [ เริ่ม ] เพื่ออ่าน !"}",
                  style: deviceState == DeviceState.running
                      ? TextStyle(fontSize: 22, color: Colors.green)
                      : TextStyle(fontSize: 22, color: Colors.red)),
            ),

            startStopTimerGraph(), // ok
          ],
        ),
      ),
    );
  }

// widget
  Widget startStopTimerGraph() {
    return Container(
      margin: const EdgeInsets.fromLTRB(40, 00, 40, 00.0),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.purple),
        borderRadius: BorderRadius.circular(10.0),
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.5),
            spreadRadius: 2,
            blurRadius: 5,
            offset: Offset(0, 3), // changes position of shadow
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton(
                child: const Text(
                  'เริ่ม',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: deviceState == DeviceState.stopped
                      ? Colors.lightGreen
                      : Colors.grey,
                ),
                onPressed: deviceState == DeviceState.running
                    ? null
                    : () async {
                        await _sendCommand("start");
                        _startTimer();
                        setState(() {
                          deviceState = DeviceState.running;
                          fsrValues
                              .clear(); // Clear previous values when starting
                        });
                      },
              ),
              ElevatedButton(
                  child: const Text(
                    'หยุด',
                    style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: deviceState == DeviceState.running
                        ? Colors.redAccent
                        : Colors.white,
                  ),
                  onPressed: deviceState == DeviceState.stopped
                      ? null
                      : () async {
                          await _sendCommand("stop");
                          _stopTimer();
                          setState(() {
                            deviceState = DeviceState.stopped;
                          });
                        }),
            ],
          ),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            deviceState == DeviceState.stopped && aggregateValues.length > 0
                ? ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                    ),
                    child: Text(
                      "กราฟ",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          // builder: (context) => ChartScreen(spots: graphSpots),
                          builder: (context) =>
                              FsrChartScreen(title: "FSR", fsrDatas: fsrValues),
                        ),
                      );
                    },
                  )
                : Container(),
            deviceState == DeviceState.stopped && aggregateValues.length > 0
                ? ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                    ),
                    child: Text(
                      "บันทึก",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => HomePage(
                              data:
                                  fsrValues.map((e) => e.toDouble()).toList()),
                        ),
                      );
                    },
                  )
                : Container(),
          ])
        ],
      ),
    );
  }
}
