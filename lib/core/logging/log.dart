import 'dart:developer' as developer;

/// Single logging entry point. Replace the body to forward to Sentry if needed.
void logError(String where, Object error, [StackTrace? stack]) {
  developer.log('$where: $error', name: 'iotkit', error: error, stackTrace: stack);
}

void logInfo(String message) {
  developer.log(message, name: 'iotkit');
}
