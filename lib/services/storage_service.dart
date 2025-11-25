// filepath: lib/services/storage_service.dart
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:supabase_flutter/supabase_flutter.dart';

class StorageService {
  final _c = Supabase.instance.client;

  /// Upload product image to 'products' bucket
  Future<String> uploadProductImage(File file) async {
    final ext = p.extension(file.path);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = '$timestamp$ext';

    await _c.storage
        .from('products')
        .upload(path, file, fileOptions: const FileOptions(upsert: true));

    return _c.storage.from('products').getPublicUrl(path);
  }

  /// Upload avatar image to 'avatars' bucket
  Future<String> uploadAvatarImage(File file, String userId) async {
    final ext = p.extension(file.path);
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = '${userId}_$timestamp$ext';

    await _c.storage
        .from('avatars')
        .upload(path, file, fileOptions: const FileOptions(upsert: true));

    return _c.storage.from('avatars').getPublicUrl(path);
  }
}
