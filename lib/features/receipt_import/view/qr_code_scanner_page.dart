import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:paperless_mobile/features/receipt_import/processing/qr_code_decoder.dart';
import 'package:paperless_mobile/features/receipt_import/service/receipt_url.dart';
import 'package:paperless_mobile/features/scanner/constants/constants.dart';
import 'package:paperless_mobile/features/scanner/view/focusable_camera_view.dart';
import 'package:paperless_mobile/generated/l10n/app_localizations.dart';

/// Scans the QR code of a digital receipt and pops with its [Uri].
class QrCodeScannerPage extends StatefulWidget {
  const QrCodeScannerPage({super.key});

  @override
  State<QrCodeScannerPage> createState() => _QrCodeScannerPageState();
}

class _QrCodeScannerPageState extends State<QrCodeScannerPage> {
  late final Future<List<CameraDescription>> _availableCameras;

  bool _isDecoding = false;
  bool _isDone = false;
  bool _hasUnsupportedCode = false;
  int _frameCount = 0;

  @override
  void initState() {
    super.initState();
    _availableCameras = availableCameras();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  @override
  void dispose() {
    _isDone = true;
    SystemChrome.setPreferredOrientations([]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(S.of(context)!.scanReceiptQrCode)),
      body: FutureBuilder<List<CameraDescription>>(
        future: _availableCameras,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final error = snapshot.error;
            final message = error is CameraException
                ? mapCameraErrorCode(error.code)
                : error.toString();
            return Center(child: Text(message));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final cameras = snapshot.data!;
          if (cameras.isEmpty) {
            return const Center(child: Text('No cameras found'));
          }
          final camera = cameras.firstWhere(
            (camera) => camera.lensDirection == CameraLensDirection.back,
            orElse: () => cameras.first,
          );
          return Column(
            children: [
              Expanded(
                child: FocusableCameraView(
                  camera: camera,
                  resolutionPreset: ResolutionPreset.high,
                  onControllerInitialized: _startScanning,
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    _hasUnsupportedCode
                        ? S.of(context)!.qrCodeContainsNoReceiptLink
                        : S.of(context)!.scanReceiptQrCodeHint,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _startScanning(CameraController controller) {
    if (_isDone || controller.value.isStreamingImages) return;
    controller.startImageStream((image) => _onFrame(controller, image));
  }

  Future<void> _onFrame(CameraController controller, CameraImage image) async {
    // Skip frames which arrive while the previous one is still being processed.
    if (_isDone || _isDecoding) return;
    _isDecoding = true;
    try {
      const variants = QrCodePreprocessing.values;
      final content = await decodeQrCode(
        image,
        preprocessing: variants[_frameCount++ % variants.length],
      );
      if (content == null || _isDone || !mounted) return;

      final url = parseReceiptUrl(content);
      if (url == null) {
        setState(() => _hasUnsupportedCode = true);
        return;
      }

      _isDone = true;
      unawaited(HapticFeedback.mediumImpact());
      Navigator.of(context).pop(url);
    } finally {
      _isDecoding = false;
    }
  }
}
