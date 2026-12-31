import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paperless_mobile/features/scanner/models/torch_session.dart';

/// Records the flash modes it is asked to set, or fails like a camera
/// without a flash.
class _FakeCamera {
  final bool hasFlash;
  final List<FlashMode> modes = [];

  _FakeCamera({this.hasFlash = true});

  Future<void> setFlashMode(FlashMode mode) async {
    if (!hasFlash) {
      throw CameraException('setFlashModeFailed', 'No flash');
    }
    modes.add(mode);
  }
}

void main() {
  group('TorchSession (#727)', () {
    test('is off initially and leaves new cameras alone', () async {
      final torch = TorchSession();
      final camera = _FakeCamera();

      expect(torch.enabled, isFalse);
      expect(await torch.applyTo(camera.setFlashMode), isTrue);
      expect(camera.modes, isEmpty);
    });

    test('toggle switches the torch on and off', () async {
      final torch = TorchSession();
      final camera = _FakeCamera();

      expect(await torch.toggle(camera.setFlashMode), isTrue);
      expect(torch.enabled, isTrue);
      expect(await torch.toggle(camera.setFlashMode), isTrue);
      expect(torch.enabled, isFalse);
      expect(camera.modes, [FlashMode.torch, FlashMode.off]);
    });

    test('keeps the torch on for the cameras of later pages', () async {
      final torch = TorchSession();
      await torch.toggle(_FakeCamera().setFlashMode);

      // After each capture the scanner creates a new camera controller.
      final secondPage = _FakeCamera();
      final thirdPage = _FakeCamera();
      expect(await torch.applyTo(secondPage.setFlashMode), isTrue);
      expect(await torch.applyTo(thirdPage.setFlashMode), isTrue);

      expect(secondPage.modes, [FlashMode.torch]);
      expect(thirdPage.modes, [FlashMode.torch]);
      expect(torch.enabled, isTrue);
    });

    test('stays off when the camera has no flash', () async {
      final torch = TorchSession();

      expect(
        await torch.toggle(_FakeCamera(hasFlash: false).setFlashMode),
        isFalse,
      );
      expect(torch.enabled, isFalse);
    });

    test('keeps the choice when a camera rejects it until disabled', () async {
      final torch = TorchSession();
      await torch.toggle(_FakeCamera().setFlashMode);

      expect(
        await torch.applyTo(_FakeCamera(hasFlash: false).setFlashMode),
        isFalse,
      );
      expect(torch.enabled, isTrue);

      torch.disable();
      expect(torch.enabled, isFalse);
    });
  });
}
