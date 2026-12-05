/// Shared server-authoritative Date & Time helper for SirfBill Pharma.
///
/// Ensures Counter/POS bills, history, and Subscription countdowns always
/// display accurate IST (UTC+5:30) timestamps even when a client PC's
/// system clock or timezone is misconfigured.
class ServerTimeHelper {
  ServerTimeHelper._();

  // --- State: Server Clock Offset ---
  static Duration _serverOffset = Duration.zero;
  static const Duration _istOffset = Duration(hours: 5, minutes: 30);

  /// Syncs local clock offset using a UTC timestamp from the backend.
  static void syncFromServerUtc(DateTime serverUtc) {
    final normalizedUtc = serverUtc.isUtc ? serverUtc : serverUtc.toUtc();
    _serverOffset = normalizedUtc.difference(DateTime.now().toUtc());
  }

  /// Syncs local clock offset from an ISO-8601 string returned by the backend.
  static void syncFromServerString(String? rawServerTime) {
    if (rawServerTime == null || rawServerTime.trim().isEmpty) return;
    final parsed = DateTime.tryParse(rawServerTime.trim());
    if (parsed != null) {
      syncFromServerUtc(parsed);
    }
  }

  // --- Current Time (IST) ---
  /// Returns the current server-synced time in IST (UTC+5:30).
  static DateTime nowIst() {
    final syncedUtc = DateTime.now().toUtc().add(_serverOffset);
    return syncedUtc.add(_istOffset);
  }

  // --- DB Timestamp Parsing ---
  /// Parses a backend ISO-8601 timestamp (UTC or naive UTC) into IST.
  /// Falls back to [nowIst] if [raw] is null or invalid.
  static DateTime parseToIst(String? raw) {
    if (raw == null || raw.trim().isEmpty) return nowIst();
    final trimmed = raw.trim();
    final parsed = DateTime.tryParse(trimmed);
    if (parsed == null) return nowIst();

    // Backend stores UTC; if string lacks 'Z' or offset, treat as UTC.
    final utc = (trimmed.endsWith('Z') || trimmed.contains('+'))
        ? parsed.toUtc()
        : DateTime.utc(
            parsed.year,
            parsed.month,
            parsed.day,
            parsed.hour,
            parsed.minute,
            parsed.second,
            parsed.millisecond,
            parsed.microsecond,
          );
    return utc.add(_istOffset);
  }
}
