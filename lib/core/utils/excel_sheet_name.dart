/// A sheet name Excel accepts: none of `[ ] : * ? / \`, no apostrophe at
/// either end, and at most 31 characters.
String excelSheetName(String raw) {
  var name = raw.replaceAll(RegExp(r'[\[\]:*?/\\]'), '-').trim();
  if (name.length > 31) name = name.substring(0, 31);
  name = name.replaceAll(RegExp(r"^[\s']+|[\s']+$"), '');
  return name.isEmpty ? 'Report' : name;
}
