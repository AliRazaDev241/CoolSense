/// Domain models for the Admin — Logs feature.
/// Backed by GET /logs/{log_type} (see api.md).

/// The 5 log types the backend recognizes, matching the router's file
/// naming (see backend_documentation.md's logs/ folder: app.log,
/// auth.log, device.log, error.log, scheduler.log). [apiValue] is the
/// exact path segment; [label] is the chip text from the mockup.
enum LogType {
  app('app', 'App'),
  auth('auth', 'Auth'),
  device('device', 'Device'),
  error('error', 'Error'),
  scheduler('scheduler', 'Scheduler');

  const LogType(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

/// A single parsed log line. Multi-line entries (e.g. tracebacks) are
/// already grouped under one entry by the backend — see api.md's note
/// on GET /logs/{log_type}.
class LogEntry {
  const LogEntry({
    required this.timestamp,
    required this.level,
    required this.name,
    required this.message,
  });

  final String timestamp;
  final String level;
  final String name;
  final String message;

  factory LogEntry.fromJson(Map<String, dynamic> json) {
    return LogEntry(
      timestamp: json['timestamp'] as String,
      level: json['level'] as String,
      name: json['name'] as String,
      message: json['message'] as String,
    );
  }

  /// Single-line monospace format matching the mockup exactly:
  /// "2026-07-07 12:21:31,154 - INFO - watchfiles.main - 1 change detected"
  String get formattedLine => '$timestamp - $level - $name - $message';
}

class LogsResponse {
  const LogsResponse({required this.logType, required this.entries});

  final String logType;
  final List<LogEntry> entries;

  factory LogsResponse.fromJson(Map<String, dynamic> json) {
    return LogsResponse(
      logType: json['log_type'] as String,
      entries: (json['entries'] as List<dynamic>)
          .map((e) => LogEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}