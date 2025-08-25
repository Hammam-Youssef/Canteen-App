
class DateHelpers {
  /// Converts an Excel/Google Sheets serial date to a DateTime
  static DateTime? excelSerialToDate(dynamic serial) {
    if (serial is num) {
      return DateTime(1899, 12, 30).add(Duration(days: serial.toInt()));
    }
    return null;
  }

  /// Formats either an ISO date string or an Excel/Sheets serial date
  static String formatDate(dynamic dateValue) {
    final isoDateRegex = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    if (dateValue is String) {
      if (isoDateRegex.hasMatch(dateValue)) {
        return dateValue;
      }

      final parsed = int.tryParse(dateValue);
      if (parsed != null) {
        final date = excelSerialToDate(parsed);
        return _formatDateTime(date);
      }
    }

    if (dateValue is num) {
      final date = excelSerialToDate(dateValue);
      return _formatDateTime(date);
    }

    return 'Unknown Date';
  }

  static String _formatDateTime(DateTime? date) {
    if (date == null) return 'Unknown Date';
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }
}
