import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/comment_model.dart';

class CommentProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  List<CommentModel> comments = [];
  bool isLoading = false;
  bool isSubmitting = false;
  String? errorMessage;

  // -------------------------------
  // FETCH COMMENTS FOR A POST
  // -------------------------------
  Future<void> fetchComments(String postId) async {
    isLoading = true;
    errorMessage = null;
    comments = [];
    notifyListeners();

    try {
      final response = await _supabase
          .from('comments')
          .select('*, comment_images(*), profiles(name, avatar_url)')
          .eq('post_id', postId)
          .order('created_at', ascending: true);

      comments = (response as List)
          .map((json) => CommentModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      errorMessage = 'Failed to load comments.';
    }

    isLoading = false;
    notifyListeners();
  }

  // -------------------------------
  // ADD COMMENT
  // -------------------------------
  Future<bool> addComment({
    required String postId,
    required String content,
    required List<Uint8List> imageBytesList,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      errorMessage = 'You must be logged in to comment.';
      notifyListeners();
      return false;
    }

    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      final commentResponse = await _supabase
          .from('comments')
          .insert({'post_id': postId, 'user_id': userId, 'content': content})
          .select('*, comment_images(*), profiles(name, avatar_url)')
          .single();

      final commentId = commentResponse['id'] as String;

      for (final bytes in imageBytesList) {
        final imageUrl = await _uploadImage(
          bucket: 'comment-images',
          bytes: bytes,
          folder: commentId,
        );

        await _supabase.from('comment_images').insert({
          'comment_id': commentId,
          'image_url': imageUrl,
        });
      }

      // Re-fetch this single comment so it includes the freshly uploaded images
      final refreshed = await _supabase
          .from('comments')
          .select('*, comment_images(*), profiles(name, avatar_url)')
          .eq('id', commentId)
          .single();

      comments.add(CommentModel.fromJson(refreshed));

      isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Failed to add comment. Please try again.';
      isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  // -------------------------------
  // UPDATE COMMENT
  // -------------------------------
  Future<bool> updateComment({
    required String commentId,
    required String content,
    required List<Uint8List> newImageBytesList,
    required List<String> imageUrlsToDelete,
  }) async {
    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _supabase
          .from('comments')
          .update({'content': content})
          .eq('id', commentId);

      for (final url in imageUrlsToDelete) {
        await _deleteImageByUrl(bucket: 'comment-images', url: url);
        await _supabase.from('comment_images').delete().eq('image_url', url);
      }

      for (final bytes in newImageBytesList) {
        final imageUrl = await _uploadImage(
          bucket: 'comment-images',
          bytes: bytes,
          folder: commentId,
        );

        await _supabase.from('comment_images').insert({
          'comment_id': commentId,
          'image_url': imageUrl,
        });
      }

      final refreshed = await _supabase
          .from('comments')
          .select('*, comment_images(*), profiles(name, avatar_url)')
          .eq('id', commentId)
          .single();

      final index = comments.indexWhere((c) => c.id == commentId);
      if (index != -1) {
        comments[index] = CommentModel.fromJson(refreshed);
      }

      isSubmitting = false;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Failed to update comment.';
      isSubmitting = false;
      notifyListeners();
      return false;
    }
  }

  // -------------------------------
  // DELETE COMMENT
  // -------------------------------
  Future<bool> deleteComment(String commentId, List<String> imageUrls) async {
    try {
      for (final url in imageUrls) {
        await _deleteImageByUrl(bucket: 'comment-images', url: url);
      }

      await _supabase.from('comments').delete().eq('id', commentId);

      comments.removeWhere((c) => c.id == commentId);
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Failed to delete comment.';
      notifyListeners();
      return false;
    }
  }

  // -------------------------------
  // STORAGE HELPERS
  // -------------------------------
  Future<String> _uploadImage({
    required String bucket,
    required Uint8List bytes,
    required String folder,
  }) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
    final path = '$folder/$fileName';

    await _supabase.storage
        .from(bucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );

    return _supabase.storage.from(bucket).getPublicUrl(path);
  }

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

  void clear() {
    comments = [];
    errorMessage = null;
  }
}
