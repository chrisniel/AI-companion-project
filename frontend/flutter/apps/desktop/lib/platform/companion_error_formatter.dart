import 'dart:async';

import 'package:companion_api/companion_api.dart';

/// Translates raw transport, socket, and runtime exceptions into plain-English,
/// non-technical copy for the desktop UI without affecting backend runtime logs.
String formatCompanionError(
  Object error, {
  String? offlineMessage,
  String? timeoutMessage,
}) {
  final friendlyOffline = offlineMessage ??
      "Can't reach AI Companion right now. Make sure the local service is running and try again.";
  final friendlyTimeout = timeoutMessage ??
      'That took longer than expected. Please try again in a moment.';

  if (error is CompanionApiException) {
    final msg = error.message.trim();
    if (_looksLikeTransportError(msg)) {
      return friendlyOffline;
    }
    if (error.statusCode == 401 || error.statusCode == 403) {
      return msg.isNotEmpty
          ? msg
          : 'Your profile session expired. Please re-select your profile.';
    }
    if (msg.isNotEmpty) {
      return msg;
    }
  }

  if (error is TimeoutException) {
    return friendlyTimeout;
  }

  final raw = error.toString().trim();
  if (_looksLikeTransportError(raw)) {
    return friendlyOffline;
  }
  if (raw.contains('TimeoutException') ||
      raw.toLowerCase().contains('timed out')) {
    return friendlyTimeout;
  }

  var cleaned = raw;
  for (final prefix in const <String>[
    'Exception: ',
    'StateError: ',
    'Bad state: ',
  ]) {
    if (cleaned.startsWith(prefix)) {
      cleaned = cleaned.substring(prefix.length).trim();
    }
  }
  return cleaned.isEmpty ? 'Something went wrong. Please try again.' : cleaned;
}

bool _looksLikeTransportError(String text) {
  return text.contains('SocketException') ||
      text.contains('ClientException') ||
      text.contains('errno = 1225') ||
      text.contains('refused the network connection') ||
      text.contains('Connection refused') ||
      text.contains('Failed host lookup');
}
