/// Dates are stored as local ISO-8601 strings (no time zone suffix) so that
/// calendar-day calculations behave the same after a round trip.
String encodeDate(DateTime date) => date.toLocal().toIso8601String();

String? encodeNullableDate(DateTime? date) =>
    date == null ? null : encodeDate(date);

DateTime decodeDate(String value) => DateTime.parse(value).toLocal();

DateTime? decodeNullableDate(String? value) =>
    value == null ? null : decodeDate(value);
