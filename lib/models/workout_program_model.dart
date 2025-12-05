import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class WorkoutProgram {
  String id;
  String name;
  int? startDay; // 1 = Monday, 7 = Sunday (optional)
  List<WorkoutDay> days;

  WorkoutProgram({required this.id, required this.name, List<WorkoutDay>? days})
      : days = days ?? [];

  factory WorkoutProgram.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return WorkoutProgram(
      id: doc.id,
      name: data['name'] ?? '',
      // days left empty; service will populate the days separately
      days: [],
    )..startDay = (data['startDay'] as num?)?.toInt();
  }

  // Helper to create a minimal program object when only id/name/startDay known
  WorkoutProgram.withStartDay({required this.id, required this.name, this.startDay, List<WorkoutDay>? days}) : days = days ?? [];
}

class WorkoutDay {
  String id;
  String name;
  List<Exercise> exercises;

  WorkoutDay({required this.id, required this.name, List<Exercise>? exercises})
      : exercises = exercises ?? [];

  factory WorkoutDay.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return WorkoutDay(
      id: doc.id,
      name: data['name'] ?? '',
      exercises: (data['exercises'] as List<dynamic>? ?? [])
          .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'exercises': exercises.map((e) => e.toJson()).toList(),
    };
  }
}

class Exercise {
  String id;
  String name;
  List<ExerciseSet> sets;

  Exercise({String? id, required this.name, List<ExerciseSet>? sets})
      : id = id ?? const Uuid().v4(),
        sets = sets ?? [ExerciseSet(reps: 8, weight: 50)];

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        id: json['id'] as String?,
        name: json['name'] as String,
        sets: (json['sets'] as List<dynamic>? ?? [])
            .map((e) => ExerciseSet.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'sets': sets.map((e) => e.toJson()).toList(),
      };
}

class ExerciseSet {
  String id;
  int reps;
  double weight;

  ExerciseSet({String? id, required this.reps, required this.weight})
      : id = id ?? const Uuid().v4();

  factory ExerciseSet.fromJson(Map<String, dynamic> json) => ExerciseSet(
        id: json['id'] as String?,
        reps: json['reps'] as int,
        weight: (json['weight'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'reps': reps,
        'weight': weight,
      };
}
