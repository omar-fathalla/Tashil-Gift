/// TAG-185: how many wheel chances can each get a gift. [slots] holds the stock
/// rows every chance may draw from (indexes into [units], the pieces left in
/// each row), so a row that two tiers share is counted once. A chance moves to
/// another of its rows when that leaves room for the next one. The server does
/// the same (playableChances in functions/security_functions.js).
int playableChances(List<List<int>> slots, List<int> units) {
  final held = [for (final _ in units) <int>[]];

  bool place(int slot, Set<int> tried) {
    for (final row in slots[slot]) {
      if (!tried.add(row)) continue;
      final holders = held[row];
      if (holders.length < units[row]) {
        holders.add(slot);
        return true;
      }
      final at = holders.indexWhere((other) => place(other, tried));
      if (at != -1) {
        holders[at] = slot;
        return true;
      }
    }
    return false;
  }

  return [
    for (var i = 0; i < slots.length; i++)
      if (place(i, <int>{})) i,
  ].length;
}
