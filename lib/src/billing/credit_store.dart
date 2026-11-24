/// Persistence for the license key. An interface, so tests inject a fake and
/// the offline demo needs no platform channel.
library;

import 'package:shared_preferences/shared_preferences.dart';

abstract class CreditStore {
  Future<String?> read();
  Future<void> write(String key);
  Future<void> clear();
}

/// The production store. One key, one value — no account, no user table.
class SharedPreferencesCreditStore implements CreditStore {
  static const String keyName = 'valoric.license_key';

  const SharedPreferencesCreditStore();

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(keyName);

  @override
  Future<void> write(String key) async =>
      (await SharedPreferences.getInstance()).setString(keyName, key);

  @override
  Future<void> clear() async =>
      (await SharedPreferences.getInstance()).remove(keyName);
}

/// Keeps the key only for the life of the process. Used by widget tests and by
/// the offline demo, where nothing is sold.
class InMemoryCreditStore implements CreditStore {
  InMemoryCreditStore([this._value]);

  String? _value;

  @override
  Future<String?> read() async => _value;

  @override
  Future<void> write(String key) async => _value = key;

  @override
  Future<void> clear() async => _value = null;
}
