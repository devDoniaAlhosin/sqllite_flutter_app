import 'package:shared_preferences/shared_preferences.dart';

/// Low-level SharedPreferences access.
///
/// The only place that opens [SharedPreferences.getInstance()].
/// Higher layers ask this for the prefs object — they never call
/// `getInstance()` themselves.
class PrefsService {
  SharedPreferences? _prefs;

  Future<SharedPreferences> get prefs async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }
}
