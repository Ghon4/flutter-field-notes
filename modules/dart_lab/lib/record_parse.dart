/// Records, for returning two things without inventing a class or a sentinel.
///
/// The failure it prevents: `int parse(String)` returning -1 for "not a
/// number", which works until a real value is -1, or a nullable plus an
/// out-parameter that callers forget to read.
({int? value, String? error}) parseQuantity(String raw) {
  final text = raw.trim();
  if (text.isEmpty) {
    return (value: null, error: 'nothing entered');
  }
  final value = int.tryParse(text);
  if (value == null) {
    return (value: null, error: 'not a number');
  }
  if (value < 0) {
    return (value: null, error: 'cannot be negative');
  }
  return (value: value, error: null);
}
