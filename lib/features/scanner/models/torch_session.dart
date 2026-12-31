import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

/// Sets the flash mode of the current camera, e.g. a
/// [CameraController.setFlashMode] tear-off.
typedef FlashModeSetter = Future<void> Function(FlashMode mode);

/// Remembers whether the user wants the torch on for the whole scan session.
///
/// The scanner disposes its [CameraController] after every capture and
/// creates a new one (with the flash off) when it returns to live detection.
/// Keeping the user's choice here, outside of the controller, lets the torch
/// come back on for every page until the user switches it off.
class TorchSession {
  bool _enabled = false;

  /// Whether the user has switched the torch on.
  bool get enabled => _enabled;

  /// Switches the torch on or off using [setFlashMode].
  ///
  /// Returns `false` and keeps the previous state if the camera rejects the
  /// change, for example because it has no flash.
  Future<bool> toggle(FlashModeSetter setFlashMode) async {
    final wanted = !_enabled;
    if (!await _setTorch(setFlashMode, wanted)) {
      return false;
    }
    _enabled = wanted;
    return true;
  }

  /// Applies the remembered choice to a newly initialized camera.
  ///
  /// Does nothing if the torch is off, since new cameras start with the flash
  /// off. Returns `false` if the camera rejected the torch; the choice is
  /// kept, so the caller can call [disable] if that camera is still in use.
  Future<bool> applyTo(FlashModeSetter setFlashMode) async {
    if (!_enabled) {
      return true;
    }
    return _setTorch(setFlashMode, true);
  }

  /// Forgets the user's choice without touching the camera, e.g. after the
  /// current camera rejected the torch.
  void disable() => _enabled = false;

  Future<bool> _setTorch(FlashModeSetter setFlashMode, bool on) async {
    try {
      await setFlashMode(on ? FlashMode.torch : FlashMode.off);
      return true;
    } on CameraException catch (e) {
      debugPrint('Could not switch torch ${on ? 'on' : 'off'}: ${e.code}');
      return false;
    }
  }
}
