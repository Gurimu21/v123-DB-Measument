import 'package:hive/hive.dart';

part 'baby_model.g.dart';

@HiveType(typeId: 0)
class Baby {
  @HiveField(0)
  final int id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final String memo;

  @HiveField(3)
  List<double> suckingForce1;

  @HiveField(4)
  List<double> suckingForce2;

  Baby({
    required this.id,
    required this.name,
    required this.memo,
    this.suckingForce1 = const [],
    this.suckingForce2 = const [],
  });
}
