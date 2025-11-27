import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fitsense/models/workout_program_model.dart';

class WorkoutService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get the workout programs stream for the current user
  Stream<List<WorkoutProgram>> getWorkoutPrograms() {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value([]);
    }
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => WorkoutProgram.fromFirestore(doc)).toList();
    });
  }

  // Create a new workout program
  Future<void> createWorkoutProgram(String name) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('workoutPrograms')
          .add({'name': name});
    }
  }

  // Get the workout days for a specific program
  Stream<List<WorkoutDay>> getWorkoutDays(String programId) {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value([]);
    }
    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('workoutPrograms')
        .doc(programId)
        .collection('days')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => WorkoutDay.fromFirestore(doc)).toList();
    });
  }

  // Save a single workout day
  Future<void> saveWorkoutDay(String programId, WorkoutDay day) async {
    final user = _auth.currentUser;
    if (user != null) {
      final dayRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('workoutPrograms')
          .doc(programId)
          .collection('days')
          .doc(day.id);

      await dayRef.set(day.toFirestore());
    }
  }

  // Delete a workout day
  Future<void> deleteWorkoutDay(String programId, String dayId) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('workoutPrograms')
          .doc(programId)
          .collection('days')
          .doc(dayId)
          .delete();
    }
  }

  // Delete a workout program
  Future<void> deleteWorkoutProgram(String programId) async {
    final user = _auth.currentUser;
    if (user != null) {
      final programRef = _firestore
          .collection('users')
          .doc(user.uid)
          .collection('workoutPrograms')
          .doc(programId);

      // Delete all days in the program first
      final daysSnapshot = await programRef.collection('days').get();
      for (final doc in daysSnapshot.docs) {
        await doc.reference.delete();
      }

      // Delete the program itself
      await programRef.delete();
    }
  }
}
