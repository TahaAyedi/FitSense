import 'dart:async';
import 'dart:io';
import 'package:pedometer/pedometer.dart';

class PedometerService {
  final StreamController<int> _stepCountController =
      StreamController<int>.broadcast();

  Stream<int> get stepCountStream => _stepCountController.stream;

  StreamSubscription<StepCount>? _subscription;
  bool _isRetrying = false;
  int _retryDelaySeconds = 3;

  /// Initialize the pedometer service.
  /// Note: we do not request runtime permissions here to avoid plugin compile issues;
  /// ensure ACTIVITY_RECOGNITION is enabled in app settings if running on Android 10+.
  Future<void> initialize() async {
    // Emit an initial value so UI can show 0 immediately while we wait.
    _stepCountController.add(0);

    try {
      // If there's an existing subscription, cancel it before creating a new one.
      await _subscription?.cancel();

      _subscription = Pedometer.stepCountStream.listen(
        (StepCount event) {
          final steps = event.steps;
          _stepCountController.add(steps);
        },
        onError: (error) async {
          print('Pedometer error: $error');
          _stepCountController.addError(error);
          // Try to reinitialize after a short backoff to recover from transient errors
          if (!_isRetrying) {
            _isRetrying = true;
            await Future.delayed(Duration(seconds: _retryDelaySeconds));
            _isRetrying = false;
            try {
              await initialize();
            } catch (e) {
              print('Error retrying pedometer init: $e');
            }
          }
        },
        cancelOnError: true,
      );
    } catch (e) {
      print('Error initializing pedometer: $e');
      _stepCountController.addError(e);
    }
  }

  void dispose() {
    _subscription?.cancel();
    _stepCountController.close();
  }
}
