import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Decides once per launch whether this phone can afford blur and motion.
/// Low-memory Android phones and Android 9 or older get solid surfaces.
/// The user never sees a switch for this.
final effectsAllowedProvider = FutureProvider<bool>((ref) async {
  if (!Platform.isAndroid) return true;
  final info = await DeviceInfoPlugin().androidInfo;
  return !info.isLowRamDevice && info.version.sdkInt >= 29;
});

/// Until detection finishes, solid surfaces are used. Low-end phones never flash blur.
final effectsEnabledProvider = Provider<bool>((ref) {
  return ref.watch(effectsAllowedProvider).asData?.value ?? false;
});
