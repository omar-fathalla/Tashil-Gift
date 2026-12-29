/// Keeps the last computed value until one of its inputs changes (TAG-261).
///
/// Inputs are compared with `==`, so a list counts as changed when it is
/// another list: every snapshot of a live query brings a new one.
class Memo<T> {
  List<Object?>? _inputs;
  late T _value;

  T of(List<Object?> inputs, T Function() compute) {
    final last = _inputs;
    if (last != null && last.length == inputs.length) {
      var same = true;
      for (var i = 0; same && i < inputs.length; i++) {
        same = last[i] == inputs[i];
      }
      if (same) return _value;
    }
    final value = compute();
    _inputs = inputs;
    return _value = value;
  }
}
