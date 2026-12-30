/// The iPhone app never records (TAG-349). Nothing is registered, so a call to
/// `AudioRecorder` there throws MissingPluginException.
class RecordIosEmpty {
  static void registerWith() {}
}
