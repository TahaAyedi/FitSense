import 'dart:async';
import 'package:pedometer/pedometer.dart';

class PedometerService {
  final StreamController<int> _stepCountController =
      StreamController<int>.broadcast();

  Stream<int> get stepCountStream => _stepCountController.stream; // ✅ Getter du flux

  // ✅ Méthode demandée dans ton erreur
  Stream<int> getStepCountStream() => _stepCountController.stream;

  StreamSubscription<StepCount>? _subscription;

  void initialize() {
    try {
      _subscription = Pedometer.stepCountStream.listen((StepCount event) {
        _stepCountController.add(event.steps);
      }, onError: (error) {
        print('Pedometer error: $error');
      });
    } catch (e) {
      print('Error initializing pedometer: $e');
    }
  }

  void dispose() {
    _subscription?.cancel();
    _stepCountController.close();
  }
}
