import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:v1/ble_control_screen.dart';
import 'package:v1/models/baby_model.dart';
import 'package:v1/screens/homepage.dart'; // Add this import

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();

  // Register adapter
  Hive.registerAdapter(BabyAdapter());

  // Open a box
  await Hive.openBox<Baby>('babiesBox');
  runApp(const FlutterBLEApp());
}

class FlutterBLEApp extends StatelessWidget {
  const FlutterBLEApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sucking Force',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.purple),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  static List<Widget> _widgetOptions = <Widget>[
    BLEScanScreen(),
    HomePage(data: []), // Ensure HomePage is properly referenced
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _widgetOptions.elementAt(_selectedIndex),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.bluetooth),
            label: 'สแกน',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list),
            label: 'รายชื่อ',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.amber[800],
        onTap: _onItemTapped,
      ),
    );
  }
}

class BLEScanScreen extends StatefulWidget {
  const BLEScanScreen({Key? key}) : super(key: key);

  @override
  _BLEScanScreenState createState() => _BLEScanScreenState();
}

class _BLEScanScreenState extends State<BLEScanScreen> {
  late StreamSubscription<List<ScanResult>> _scanSubscription;
  List<ScanResult> scanResults = [];

  @override
  void initState() {
    super.initState();
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));
    _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      setState(() {
        // scanResults = results;
        scanResults = results.where((r) {
          final deviceName = r.device.name.toLowerCase();
          return deviceName.contains('esp32') ||
              deviceName.contains('cmu'); // anan edit
        }).toList();
      });
    });
  }

  /// Start scanning for devices
  void _startScan() {
    FlutterBluePlus.startScan(timeout: const Duration(seconds: 4));
    _scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      setState(() {
        scanResults = results.where((r) {
          final deviceName = r.device.name.toLowerCase();
          return deviceName.contains('esp32') ||
              deviceName.contains(
                  'cmu'); // Filter for devices with "esp32" in their name
        }).toList();
      });
    });
  }

  /// Stop and refresh the scan
  void _refreshScan() {
    FlutterBluePlus.stopScan(); // Stop the current scan
    setState(() {
      scanResults = []; // Clear previous results
    });
    _startScan(); // Start a new scan
  }

  @override
  void dispose() {
    _scanSubscription.cancel();
    FlutterBluePlus.stopScan();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: AppBar(title: const Text('Scan BLE Devices')),
      appBar: AppBar(
        title: const Text('ค้นหาอุปกรณ์'),
        // title: CardWidgetNoTitle(
        //     title: "NeoSmartNip: เลือกอุปกรณ์", color: Colors.purple),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshScan, // Call refresh scan method
            tooltip: 'รีเฟรช',
          ),
        ],
      ),
      body: scanResults.isEmpty
          ? const Center(
              child: Text(
                'ไม่พบอุปกรณ์ !  กด Refresh',
                style: TextStyle(fontSize: 18, color: Colors.red),
              ),
            )
          : ListView.builder(
              itemCount: scanResults.length,
              itemBuilder: (context, index) {
                var result = scanResults[index];
                return ListTile(
                  title: Text(result.device.name.isNotEmpty
                      ? result.device.name
                      : "ไม่รู้ชื่อ"),
                  subtitle: Text(result.device.id.toString()),
                  trailing: ElevatedButton(
                    onPressed: () async {
                      await result.device.connect();
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              BLEControlScreen(device: result.device),
                          // SuckingForceMonitorApp(device: result.device),
                        ),
                      );
                    },
                    child: const Text('เชื่อมต่อ'),
                  ),
                );
              },
            ),
    );
  }
}
