/// Errors raised by [IrailApiService].
sealed class IrailException implements Exception {
  const IrailException(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// No answer: offline, DNS failure, connection reset or timeout.
class IrailNetworkException extends IrailException {
  const IrailNetworkException(super.message, {this.isTimeout = false});

  final bool isTimeout;
}

/// iRail answered with a non-200 status.
///
/// iRail errors usually look like
/// `{"exception": "RequestedStopNotFoundException", "message": "..."}`
/// (see `PlannerFragment.showErrorDialog` in the Android app).
class IrailHttpException extends IrailException {
  const IrailHttpException(
    this.statusCode,
    super.message, {
    this.exceptionName,
    this.body,
  });

  final int statusCode;

  /// iRail's `exception` field, e.g. `RequestedStopNotFoundException`.
  final String? exceptionName;

  /// Raw body (truncated), for diagnostics.
  final String? body;

  /// iRail could not find one of the stations of the request.
  bool get isStationNotFound =>
      exceptionName == 'RequestedStopNotFoundException' ||
      (statusCode == 404 && message.toLowerCase().contains('station'));

  bool get isServerError => statusCode >= 500;
}

/// The body could not be read as the expected JSON.
class IrailFormatException extends IrailException {
  const IrailFormatException(super.message);
}
