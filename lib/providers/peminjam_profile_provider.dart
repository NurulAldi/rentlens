import 'dart:io';
import 'package:flutter/foundation.dart';
import '../models/session.dart';
import '../repositories/user_repository.dart';
import '../services/storage_service.dart';

class PeminjamProfileProvider extends ChangeNotifier {
  final _repo = UserRepository();
  final _storage = StorageService();

  String _name = '';
  String _bio = '';
  String? _imageAsset;
  String? _imagePath;
  DateTime? _joinDate;
  bool _isVerified = true;

  PeminjamProfileProvider() {
    _loadFromSession();
  }

  // Getters
  String get name => _name;
  String get bio => _bio;
  String? get imageAsset => _imageAsset;
  String? get imagePath => _imagePath;
  DateTime? get joinDate => _joinDate;
  bool get isVerified => _isVerified;

  // Load data dari Session
  void _loadFromSession() {
    final user = Session.currentUser;
    if (user == null) return;

    // Gunakan username dari database
    _name = user.username;
    _bio = user.bio ?? '';
    _imageAsset = user.profileImage;
    _imagePath = null; // Clear local path when loading from session
    _joinDate = user.joinDate;
    _isVerified = user.isVerified;
    notifyListeners();
  }

  // Reload data from Supabase (call after login/signup)
  Future<void> reloadFromSupabase() async {
    try {
      final user = await _repo.getCurrentProfile();
      if (user != null) {
        Session.currentUser = user;
        _loadFromSession();
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
    }
  }

  // Legacy method for backwards compatibility
  void reloadFromSession() {
    _loadFromSession();
  }

  // Update profile (with Supabase upload)
  Future<String?> updateProfile({
    String? username,
    required String bio,
    File? imageFile,
  }) async {
    try {
      String? avatarUrl;

      // Upload image to Supabase Storage if provided
      if (imageFile != null) {
        final user = Session.currentUser;
        if (user == null) return 'User not logged in';

        avatarUrl = await _storage.uploadAvatarImage(imageFile, user.username);
      }

      // Update profile in Supabase
      final (updatedUser, error) = await _repo.updateProfile(
        username: username,
        bio: bio,
        avatarUrl: avatarUrl,
      );

      if (error != null) return error;

      // Update session and local state
      if (updatedUser != null) {
        Session.currentUser = updatedUser;
        _loadFromSession();
      }

      return null; // Success
    } catch (e) {
      debugPrint('Error updating profile: $e');
      return 'Gagal update profile: $e';
    }
  }

  // Reset to session data
  void reset() {
    _loadFromSession();
  }
}
