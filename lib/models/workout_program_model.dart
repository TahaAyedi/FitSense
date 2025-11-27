
import 'package:cloud_firestore/cloud_firestore.dart';

class WorkoutProgram {
  String id;
  String name;

  WorkoutProgram({required this.id, required this.name});

  factory WorkoutProgram.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return WorkoutProgram(
      id: doc.id,
      name: data['name'] ?? '',
    );
  }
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
  String name;
  List<ExerciseSet> sets;

  Exercise({required this.name, List<ExerciseSet>? sets})
      : sets = sets ?? [ExerciseSet(reps: 8, weight: 50)];

  factory Exercise.fromJson(Map<String, dynamic> json) => Exercise(
        name: json['name'] as String,
        sets: (json['sets'] as List<dynamic>? ?? [])
            .map((e) => ExerciseSet.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'sets': sets.map((e) => e.toJson()).toList(),
      };
}

class ExerciseSet {
  int reps;
  double weight;

  ExerciseSet({required this.reps, required this.weight});

  factory ExerciseSet.fromJson(Map<String, dynamic> json) => ExerciseSet(
        reps: json['reps'] as int,
        weight: (json['weight'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'reps': reps,
        'weight': weight,
      };
}
