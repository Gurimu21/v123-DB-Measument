import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:v1/models/baby_model.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class BabyDetail extends StatefulWidget {
  final Baby baby;
  BabyDetail({super.key, required this.baby});

  @override
  State<BabyDetail> createState() => _BabyDetailState();
}

class _BabyDetailState extends State<BabyDetail> {
  @override
  Widget build(BuildContext context) {
    if (widget.baby.suckingForce1
        .any((value) => value.isInfinite || value.isNaN)) {
      print('Data contains invalid values (Infinity or NaN)');
      return Text('Invalid data: Contains Infinity or NaN');
    } else {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("BabyDetail"),
              Text(widget.baby.name),
              Text(widget.baby.memo),
              // Text('${widget.baby.suckingForce1}'),
              Expanded(
                // ใช้ Expanded เพื่อให้ SizedBox ขยายเต็มพื้นที่
                child: SizedBox(
                  height: MediaQuery.of(context).size.height *
                      0.4, // ปรับขนาดตามหน้าจอ
                  child: fx2ChartScreen(
                    title: 'title',
                    fsrDatas1: widget.baby.suckingForce1
                        .map((e) => (e).toInt())
                        .toList(),
                    fsrDatas2: widget.baby.suckingForce2
                        .map((e) => (e).toInt())
                        .toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}

Widget fx2ChartScreen({
  required String title,
  required List<int> fsrDatas1,
  required List<int> fsrDatas2,
}) {
  return HookBuilder(
    builder: (context) {
      final chDatas1 = useMemoized(
          () => fsrDatas1.map((e) => e.toDouble()).toList(), [fsrDatas1]);
      final chDatas2 = useMemoized(
          () => fsrDatas2.map((e) => e.toDouble()).toList(), [fsrDatas2]);

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(8.0), // ลด padding
          child: Column(
            children: [
              Expanded(
                // ใช้ Expanded เพื่อให้กราฟขยายเต็มพื้นที่
                child: buildLineChart(chDatas1, chDatas2, chDatas1.length),
              ),
            ],
          ),
        ),
      );
    },
  );
}

LineChart buildLineChart(
    List<double> data1, List<double> data2, int durationInSeconds) {
  final formatter = NumberFormat('#,##0', 'en_US');
  return LineChart(
    LineChartData(
      gridData: FlGridData(show: true),
      lineTouchData: LineTouchData(
        touchTooltipData: LineTouchTooltipData(
          getTooltipItems: (touchedSpots) {
            return touchedSpots.map((touchedSpot) {
              return LineTooltipItem(
                '${touchedSpot.x.toStringAsFixed(0)}s, '
                '${touchedSpot.y.toStringAsFixed(2)}',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              );
            }).toList();
          },
        ),
      ),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: durationInSeconds >= 900
                ? 20
                : durationInSeconds >= 600
                    ? 10
                    : durationInSeconds >= 300
                        ? 5
                        : 2,
            getTitlesWidget: (value, meta) {
              return Text(
                '${value.toInt()} s',
                style: const TextStyle(fontSize: 10),
              );
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 30, // ลด reservedSize
            getTitlesWidget: (value, meta) {
              return Text(
                formatter.format(value),
                style: const TextStyle(fontSize: 10),
              );
            },
          ),
        ),
        topTitles: AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        rightTitles: AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
      ),
      borderData: FlBorderData(show: true),
      lineBarsData: [
        LineChartBarData(
          spots: data1
              .asMap()
              .entries
              .map((entry) => FlSpot(
                  entry.key * 0.1, // Multiply by 0.1 to match 100ms intervals
                  entry.value))
              .toList(),
          //isCurved: true,
          color: Colors.blue,
          barWidth: 2,
          belowBarData: BarAreaData(show: false),
        ),
        LineChartBarData(
          spots: data2
              .asMap()
              .entries
              .map((entry) => FlSpot(
                  entry.key * 0.1, // Multiply by 0.1 to match 100ms intervals
                  entry.value))
              .toList(),
          //isCurved: true,
          color: Colors.green,
          barWidth: 2,
          belowBarData: BarAreaData(show: false),
        ),
      ],
    ),
  );
}
