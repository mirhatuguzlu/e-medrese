import 'dart:convert';

import 'package:e_medrese/data/repositories/auth_repository.dart';
import 'package:e_medrese/data/repositories/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Yalnız bu telefonda duran kişisel kayıtlar (tesbih, kaza, oyun rekorları).
/// Kullanıcıya göre ayrılır; hesap silinince [LocalStore.clear] ile silinir.
final localStoreProvider = Provider<LocalStore>(
  (ref) => LocalStore(
    ref.watch(sharedPreferencesProvider),
    ref.watch(sessionProvider.select((s) => s.valueOrNull?.user.id)) ?? '',
  ),
);

/// Kullanıcıya özel telefon kaydı; değerler JSON olarak durur.
class LocalStore {
  /// [userId]'nin kayıtları.
  LocalStore(this._prefs, String userId) : _prefix = 'local.$userId.';

  final SharedPreferences _prefs;
  final String _prefix;

  /// [key]'deki değer (int, String, List, Map…); yoksa `null`.
  Object? read(String key) => switch (_prefs.getString('$_prefix$key')) {
    final text? => jsonDecode(text),
    null => null,
  };

  /// [key]'e JSON'a çevrilebilen bir değer yazar.
  Future<void> write(String key, Object value) =>
      _prefs.setString('$_prefix$key', jsonEncode(value));

  /// Kullanıcının bütün kayıtlarını siler.
  Future<void> clear() async {
    for (final k in _prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      await _prefs.remove(k);
    }
  }
}
