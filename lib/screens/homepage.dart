import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'dart:math';
import 'package:collection/collection.dart';

import 'package:v1/models/baby_model.dart';
import 'package:v1/screens/baby_detail.dart';

class BabySearchDelegate extends SearchDelegate {
  @override
  List<Widget> buildActions(BuildContext context) {
    return [
      IconButton(
        icon: Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget buildLeading(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    final box = Hive.box<Baby>('babiesBox');
    final results = box.values.where((baby) {
      return baby.name.contains(query) || baby.memo.contains(query);
    }).toList();

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (context, index) {
        final baby = results[index];
        return ListTile(
          title: Text(baby.name),
          subtitle: Text('ชื่อมารดา: ${baby.memo}'),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => BabyDetail(baby: baby),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final box = Hive.box<Baby>('babiesBox');
    final suggestions = box.values.where((baby) {
      return baby.name.contains(query) || baby.memo.contains(query);
    }).toList();

    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (context, index) {
        final baby = suggestions[index];
        return ListTile(
          title: Text(baby.name),
          subtitle: Text('ชื่อมารดา: ${baby.memo}'),
          onTap: () {
            query = baby.name;
            showResults(context);
          },
        );
      },
    );
  }
}

// สุ่มค่า double ระหว่าง min และ max
double randomDouble(double min, double max) {
  final random = Random();
  return min + (max - min) * random.nextDouble();
}

// สุ่มค่า List<double> ที่มีขนาด length
List<double> randomDoubleList(int length, double min, double max) {
  return List.generate(length, (_) => randomDouble(min, max));
}

class HomePage extends StatefulWidget {
  final List<double> data;

  HomePage({super.key, required this.data});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('รายชื่อเด็กทารก'),
        actions: [
          IconButton(
            icon: Icon(Icons.search),
            color: Colors.blue, // Set search button color to blue
            onPressed: () {
              showSearch(
                context: context,
                delegate: BabySearchDelegate(),
              );
            },
          ),
          IconButton(
            icon: Icon(Icons.add),
            color: Colors.pink, // Set add button color to pink
            onPressed: () => _addBaby(context),
          ),
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box<Baby>('babiesBox').listenable(),
        builder: (context, Box<Baby> box, _) {
          final babies = box.values.where((baby) {
            return baby.name.contains(searchQuery) ||
                baby.memo.contains(searchQuery);
          }).toList();
          return ListView.builder(
            itemCount: babies.length,
            itemBuilder: (context, index) {
              final baby = babies[index];
              return ListTile(
                title: Text(baby.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ชื่อมารดา: ${baby.memo}'),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: Icon(Icons.delete),
                      color: Colors.red,
                      onPressed: () => _deleteBaby(context, index),
                    ),
                    IconButton(
                      icon: Icon(Icons.save),
                      color: Colors.green,
                      onPressed: () =>
                          _updateBaby(context, index, baby, widget.data),
                    ),
                  ],
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BabyDetail(baby: baby),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _addBaby(BuildContext context) async {
    final nameController = TextEditingController();
    final memoController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('เพิ่มรายชื่อ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: 'HN'),
              ),
              TextField(
                controller: memoController,
                decoration: InputDecoration(labelText: 'ชื่อมารดา'),
              ),
            ],
          ),
          actions: [
            TextButton(
              child: Text('ยกเลิก'),
              onPressed: () => Navigator.pop(context),
            ),
            TextButton(
              child: Text('บันทึก'),
              onPressed: () {
                final box = Hive.box<Baby>('babiesBox');
                final existingBaby = box.values.firstWhereOrNull(
                  (baby) => baby.name == nameController.text,
                );

                if (existingBaby != null) {
                  showDialog(
                    context: context,
                    builder: (context) {
                      return AlertDialog(
                        title: Text('ผิดพลาด'),
                        content: Text('HN ซ้ำ กรุณาตรวจสอบและลองใหม่อีกครั้ง'),
                        actions: [
                          TextButton(
                            child: Text('ตกลง'),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      );
                    },
                  );
                } else {
                  final newBaby = Baby(
                    id: DateTime.now().millisecondsSinceEpoch,
                    name: nameController.text,
                    memo: memoController.text,
                    suckingForce1: [],
                    suckingForce2: [],
                  );
                  box.add(newBaby);
                  Navigator.pop(context);
                }
              },
            ),
          ],
        );
      },
    );
  }

  void _updateBaby(BuildContext context, int index, Baby baby, var data) async {
    final nameController = TextEditingController(text: baby.name);
    final memoController = TextEditingController(text: baby.memo);

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('อัพเดทรายชื่อ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: 'HN'),
              ),
              TextField(
                controller: memoController,
                decoration: InputDecoration(labelText: 'ชื่อมารดา'),
              ),
            ],
          ),
          actions: [
            TextButton(
              child: Text('ยกเลิก'),
              onPressed: () => Navigator.pop(context),
            ),
            TextButton(
              child: Text('บันทึก'),
              onPressed: () {
                final box = Hive.box<Baby>('babiesBox');
                final existingBaby = box.values.firstWhereOrNull(
                  (b) => b.name == nameController.text && b.id != baby.id,
                );

                if (existingBaby != null) {
                  showDialog(
                    context: context,
                    builder: (context) {
                      return AlertDialog(
                        title: Text('ผิดพลาด'),
                        content:
                            Text('HN ซ้ำ!! กรุณาตรวจสอบและลองใหม่อีกครั้ง'),
                        actions: [
                          TextButton(
                            child: Text('ตกลง'),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      );
                    },
                  );
                } else {
                  List<double> d1, d2;
                  if (baby.suckingForce1.isEmpty) {
                    d1 = List<double>.from(data);
                    d2 = <double>[];
                  } else if (baby.suckingForce2.isEmpty) {
                    d1 = List<double>.from(baby.suckingForce1);
                    d2 = List<double>.from(data);
                  } else {
                    d1 = List<double>.from(baby.suckingForce2);
                    d2 = List<double>.from(data);
                  }

                  final updatedBaby = Baby(
                    id: baby.id,
                    name: nameController.text,
                    memo: memoController.text,
                    suckingForce1: d1,
                    suckingForce2: d2,
                  );
                  box.putAt(index, updatedBaby);
                  Navigator.pop(context);
                }
              },
            ),
          ],
        );
      },
    );
  }

  void _deleteBaby(BuildContext context, int index) async {
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('ลบรายชื่อ'),
          content: Text('คุณต้องการที่จะลบรายชื่อใช่หรือไม่'),
          actions: [
            TextButton(
              child: Text('ไม่'),
              onPressed: () => Navigator.pop(context),
            ),
            TextButton(
              child: Text('ใช่'),
              onPressed: () {
                Hive.box<Baby>('babiesBox').deleteAt(index);
                Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }
}
