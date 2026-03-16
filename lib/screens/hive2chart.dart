import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class Fsr2ChartScreen extends StatefulWidget {
  List<int> fsrDatas1 = [];
  List<int> fsrDatas2 = [];
  final String title; // String

  Fsr2ChartScreen({
    Key? key,
    required this.title,
    required this.fsrDatas1,
    required this.fsrDatas2,
  }) : super(key: key);

  @override
  _FsrChartScreenState createState() => _FsrChartScreenState();
}

class _FsrChartScreenState extends State<Fsr2ChartScreen> {
  List<double> chDatas1 = [];
  List<double> chDatas2 = [];

  @override
  void initState() {
    super.initState();
    chDatas1 = widget.fsrDatas1.map((e) => e.toDouble()).toList();
    chDatas2 = widget.fsrDatas2.map((e) => e.toDouble()).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('แรงดูดจุกนม 2 [${widget.title}.]'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            SizedBox(
              height: 250,
              child: buildLineChart(chDatas1, chDatas2, chDatas1.length),
            ),
          ],
        ),
      ),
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
              reservedSize: 40,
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
            isCurved: true,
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
            isCurved: true,
            // colors: [Colors.red], // Optional: Change color
            barWidth: 2,
            belowBarData: BarAreaData(show: false),
          ),
        ],
      ),
    );
  }
}
