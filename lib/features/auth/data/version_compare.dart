/// هل `1.2.0` أقدم من `1.10.0`؟ المقارنة بالأرقام لا بالنص.
bool isVersionOlder(String current, String minimum) {
  final a = _parts(current);
  final b = _parts(minimum);
  for (var i = 0; i < 3; i++) {
    if (a[i] != b[i]) return a[i] < b[i];
  }
  return false;
}

List<int> _parts(String version) {
  final numbers = version
      .split('+')
      .first
      .split('.')
      .map((part) => int.tryParse(part) ?? 0)
      .toList();
  return [...numbers, 0, 0, 0].sublist(0, 3);
}
