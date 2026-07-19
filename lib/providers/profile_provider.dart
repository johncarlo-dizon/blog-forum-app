import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile_model.dart';

class ProfileProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  ProfileModel? profile;
  bool isLoading = false;
  bool isSaving = false;
  String? errorMessage;

  // -------------------------------
  // FETCH CURRENT USER'S PROFILE
  // -------------------------------
  Future<void> fetchProfile() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return;

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();

      profile = ProfileModel.fromJson(response);
    } catch (e) {
      errorMessage = 'Failed to load profile.';
    }

    isLoading = false;
    notifyListeners();
  }

  // -------------------------------
  // UPDATE NAME
  // -------------------------------
  Future<bool> updateName(String name) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;

    isSaving = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _supabase
          .from('profiles')
          .update({
            'name': name,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);

      await fetchProfile();
      isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Failed to update name.';
      isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // -------------------------------
  // UPDATE / REPLACE AVATAR
  // -------------------------------
  Future<bool> updateAvatar(Uint8List imageBytes) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) return false;

    isSaving = true;
    errorMessage = null;
    notifyListeners();

    try {
      // Delete the old avatar file first, if one exists
      if (profile?.avatarUrl != null) {
        await _deleteImageByUrl(
          bucket: 'profile-images',
          url: profile!.avatarUrl!,
        );
      }

      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final path = '$userId/$fileName';

      await _supabase.storage
          .from('profile-images')
          .uploadBinary(
            path,
            imageBytes,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );

      final avatarUrl = _supabase.storage
          .from('profile-images')
          .getPublicUrl(path);

      await _supabase
          .from('profiles')
          .update({
            'avatar_url': avatarUrl,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);

      await fetchProfile();
      isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Failed to update avatar.';
      isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // -------------------------------
  // DELETE AVATAR (revert to no photo)
  // -------------------------------
  Future<bool> deleteAvatar() async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null || profile?.avatarUrl == null) return false;

    isSaving = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _deleteImageByUrl(
        bucket: 'profile-images',
        url: profile!.avatarUrl!,
      );

      await _supabase
          .from('profiles')
          .update({
            'avatar_url': null,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', userId);

      await fetchProfile();
      isSaving = false;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Failed to remove avatar.';
      isSaving = false;
      notifyListeners();
      return false;
    }
  }

  // -------------------------------
  // STORAGE HELPER
  // -------------------------------
  Future<void> _deleteImageByUrl({
    required String bucket,
    required String url,
  }) async {
    final marker = '/object/public/$bucket/';
    final idx = url.indexOf(marker);
    if (idx == -1) return;
    final path = url.substring(idx + marker.length);

    await _supabase.storage.from(bucket).remove([path]);
  }
}
