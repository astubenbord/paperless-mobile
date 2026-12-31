import 'package:camera/camera.dart';
import 'package:copy_with_extension/copy_with_extension.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:paperless_mobile/features/scanner/models/edge_detection_config.dart';
import 'package:paperless_mobile/features/scanner/models/auto_capture_config.dart';
import 'package:paperless_mobile/features/scanner/models/scan_result.dart';

part 'scanner_parameters.g.dart';

@CopyWith()
@JsonSerializable()
class ScannerParameters {
  const ScannerParameters({
    this.resizeThreshold = 320,
    this.borderSize = 10,
    this.medianBlurKernel = 9,
    this.approxEpsilonFactor = 0.02,
    this.morphologyKernel = 4,
    this.dilateKernel = 2,
    this.minAreaFactor = 0.03,
    this.stableDurationMs = 1000,
    this.preStableDelayMs = 1000,
    this.distanceThreshold = 50.0,
    this.minConsecutiveSimilarFrames = 3,
    this.resolutionPreset = 'max',
    this.defaultColorFilter = ScanColorFilter.none,
  });

  // EdgeDetectionConfig defaults (fast preset)
  final int resizeThreshold;
  final int borderSize;
  final int medianBlurKernel;
  final double approxEpsilonFactor;
  final int morphologyKernel;
  final int dilateKernel;
  final double minAreaFactor;

  // AutoCaptureConfig defaults
  final int stableDurationMs;
  final int preStableDelayMs;
  final double distanceThreshold;
  final int minConsecutiveSimilarFrames;

  // Camera resolution
  final String resolutionPreset;

  /// Color filter preselected when editing a newly captured or imported page.
  final ScanColorFilter defaultColorFilter;

  ResolutionPreset get resolutionPresetValue {
    return ResolutionPreset.values.firstWhere(
      (e) => e.name == resolutionPreset,
      orElse: () => ResolutionPreset.max,
    );
  }

  EdgeDetectionConfig toEdgeDetectionConfig() {
    return EdgeDetectionConfig(
      resizeThreshold: resizeThreshold,
      borderSize: borderSize,
      medianBlurKernel: medianBlurKernel,
      approxEpsilonFactor: approxEpsilonFactor,
      morphologyKernel: morphologyKernel,
      dilateKernel: dilateKernel,
      minAreaFactor: minAreaFactor,
    );
  }

  AutoCaptureConfig toAutoCaptureConfig({bool enabled = true}) {
    return AutoCaptureConfig(
      enabled: enabled,
      stableDuration: Duration(milliseconds: stableDurationMs),
      preStableDelay: Duration(milliseconds: preStableDelayMs),
      distanceThreshold: distanceThreshold,
      minConsecutiveSimilarFrames: minConsecutiveSimilarFrames,
    );
  }

  Map<String, dynamic> toJson() => _$ScannerParametersToJson(this);
  factory ScannerParameters.fromJson(Map<String, dynamic> json) =>
      _$ScannerParametersFromJson(json);
}
