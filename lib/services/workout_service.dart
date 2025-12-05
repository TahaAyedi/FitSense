import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitsense/models/workout_program_model.dart';
import 'package:uuid/uuid.dart';

class WorkoutService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Uuid _uuid = const Uuid();

  Stream<List<WorkoutProgram>> getWorkoutPrograms() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .snapshots()
        .asyncMap((snapshot) async {
      final programs = <WorkoutProgram>[];
      for (final doc in snapshot.docs) {
        final program = WorkoutProgram.fromFirestore(doc);
        final daysSnapshot = await doc.reference.collection('days').get();
        program.days = daysSnapshot.docs.map((dayDoc) => WorkoutDay.fromFirestore(dayDoc)).toList();
        programs.add(program);
      }
      return programs;
    });
  }

  Future<String?> createWorkoutProgram(String name, {List<String> days = const [], int? startDay}) async {
    final user = _auth.currentUser;
    if (user == null) return null;

    final programRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .doc();

    final programData = <String, dynamic>{
      'name': name,
      if (startDay != null) 'startDay': startDay,
    };

    await programRef.set(programData);

    List<String> daysToCreate = days;
    if (daysToCreate.isEmpty) {
      if (name == 'Push Pull Legs') {
        daysToCreate = ['Push Day', 'Pull Day', 'Leg Day'];
      } else if (name == 'Full Body') {
        daysToCreate = ['Full Body Workout'];
      } else if (name == 'Upper/Lower') {
        daysToCreate = ['Upper Body', 'Lower Body'];
      }
    }

    if (daysToCreate.isNotEmpty) {
      await _createPresetDays(programRef.collection('days'), daysToCreate);
    }
    return programRef.id;
  }

  Future<void> _createPresetDays(
      CollectionReference daysCollection, List<String> dayNames) async {
    for (final dayName in dayNames) {
      final dayId = _uuid.v4();
      final newDay = WorkoutDay(id: dayId, name: dayName, exercises: []);
      await daysCollection.doc(dayId).set(newDay.toFirestore());
    }
  }

  Future<void> deleteWorkoutProgram(String programId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final programRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .doc(programId);

    final daysSnapshot = await programRef.collection('days').get();
    for (final doc in daysSnapshot.docs) {
      await doc.reference.delete();
    }

    await programRef.delete();
  }

  Stream<List<WorkoutDay>> getWorkoutDays(String programId) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .doc(programId)
        .collection('days')
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map((doc) => WorkoutDay.fromFirestore(doc)).toList());
  }

  Future<void> saveWorkoutDay(String programId, WorkoutDay day) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .doc(programId)
        .collection('days')
        .doc(day.id)
        .set(day.toFirestore());
  }

  Future<void> deleteWorkoutDay(String programId, String dayId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .doc(programId)
        .collection('days')
        .doc(dayId)
        .delete();
  }

  Future<void> addExerciseToDay(
      String programId, String dayId, Exercise exercise) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final dayRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .doc(programId)
        .collection('days')
        .doc(dayId);

    await dayRef.update({
      'exercises': FieldValue.arrayUnion([exercise.toJson()])
    });
  }

  Future<void> updateExerciseInDay(
      String programId, String dayId, Exercise exercise) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final dayRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .doc(programId)
        .collection('days')
        .doc(dayId);

    final daySnapshot = await dayRef.get();
    if (!daySnapshot.exists) return;
    final day = WorkoutDay.fromFirestore(daySnapshot);

    final exerciseIndex = day.exercises.indexWhere((e) => e.id == exercise.id);
    if (exerciseIndex != -1) {
      day.exercises[exerciseIndex] = exercise;
      await dayRef.update({'exercises': day.exercises.map((e) => e.toJson()).toList()});
    }
  }

  Future<void> deleteExerciseFromDay(
      String programId, String dayId, String exerciseId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final dayRef = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .doc(programId)
        .collection('days')
        .doc(dayId);

    final daySnapshot = await dayRef.get();
    if (!daySnapshot.exists) return;
    final day = WorkoutDay.fromFirestore(daySnapshot);

    day.exercises.removeWhere((e) => e.id == exerciseId);
    await dayRef.update({'exercises': day.exercises.map((e) => e.toJson()).toList()});
  }
}
