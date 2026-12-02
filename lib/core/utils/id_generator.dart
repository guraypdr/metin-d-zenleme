import 'package:uuid/uuid.dart';

/// Veritabanı kayıtları için UUID v4 üretir.
abstract final class IdGenerator {
  static const Uuid _uuid = Uuid();

  static String newId({String? prefix}) {
    final String id = _uuid.v4();
    return prefix == null || prefix.isEmpty ? id : '${prefix}_$id';
  }
}
