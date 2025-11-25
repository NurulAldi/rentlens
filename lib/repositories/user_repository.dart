// filepath: lib/repositories/user_repository.dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user.dart' as m;

class UserRepository {
  final _c = Supabase.instance.client;

  Future<(m.User?, String?)> signUp({
    required String email,
    required String password,
    required String username,
    required String role,
  }) async {
    try {
      final res = await _c.auth.signUp(
        email: email,
        password: password,
        data: {'username': username, 'role': role},
      );
      final uid = res.user?.id;
      if (uid == null) return (null, 'Pendaftaran gagal');

      await _c.from('profiles').insert({
        'id': uid,
        'username': username,
        'role': role,
        'bio': null,
        'profile_image': null,
        'is_verified': true,
      });

      final prof = await getCurrentProfile();
      return (prof, null);
    } on AuthException catch (e) {
      return (null, e.message);
    } catch (e) {
      return (null, 'Terjadi kesalahan saat sign up');
    }
  }

  Future<(m.User?, String?)> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _c.auth.signInWithPassword(email: email, password: password);
      final prof = await getCurrentProfile();
      return (prof, null);
    } on AuthException catch (e) {
      return (null, e.message);
    } catch (_) {
      return (null, 'Login gagal');
    }
  }

  Future<m.User?> getCurrentProfile() async {
    final u = _c.auth.currentUser;
    if (u == null) return null;
    final row = await _c.from('profiles').select().eq('id', u.id).single();
    return m.User(
      username: row['username'] as String,
      email: u.email ?? '',
      password: '',
      role: row['role'] as String,
      profileImage: row['profile_image'] as String?,
      bio: row['bio'] as String?,
      joinDate: DateTime.parse(row['join_date'] as String),
      isVerified: (row['is_verified'] as bool?) ?? true,
    );
  }

  Future<(m.User?, String?)> updateProfile({
    String? username,
    String? bio,
    String? avatarUrl,
  }) async {
    try {
      final u = _c.auth.currentUser;
      if (u == null) return (null, 'Not authenticated');

      // Get current username before update
      final currentProfile = await getCurrentProfile();
      final oldUsername = currentProfile?.username;

      final data = <String, dynamic>{};
      if (username != null) data['username'] = username;
      if (bio != null) data['bio'] = bio;
      if (avatarUrl != null) data['profile_image'] = avatarUrl;

      if (data.isEmpty) {
        return (await getCurrentProfile(), null);
      }

      // Update profile
      await _c.from('profiles').update(data).eq('id', u.id);

      // If username changed, update owner_username in all products owned by this user
      if (username != null && oldUsername != null && username != oldUsername) {
        await _c
            .from('products')
            .update({'owner_username': username})
            .eq('owner_id', u.id); // Match by UUID, not username
      }

      final updated = await getCurrentProfile();
      return (updated, null);
    } catch (e) {
      return (null, 'Gagal update profile: $e');
    }
  }

  Future<void> signOut() => _c.auth.signOut();
}
