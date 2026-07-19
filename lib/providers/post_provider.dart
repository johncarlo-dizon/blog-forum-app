import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/post_model.dart';

class PostProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;

  List<PostModel> posts = [];
  bool isLoading = false;
  bool isLoadingMore = false;
  bool hasMore = true;
  String? errorMessage;

  static const int _pageSize = 10;
  int _currentPage = 0;

  // Currently loaded single post (for detail view)
  PostModel? currentPost;
  bool isLoadingCurrentPost = false;

  // -------------------------------
  // FETCH POSTS (paginated)
  // -------------------------------
  Future<void> fetchPosts({bool refresh = false}) async {
    if (refresh) {
      _currentPage = 0;
      posts = [];
      hasMore = true;
    }

    if (!hasMore || isLoadingMore) return;

    if (posts.isEmpty) {
      isLoading = true;
    } else {
      isLoadingMore = true;
    }
    errorMessage = null;
    notifyListeners();

    try {
      final from = _currentPage * _pageSize;
      final to = from + _pageSize - 1;

      final response = await _supabase
          .from('posts')
          .select('*, post_images(*), profiles(name, avatar_url)')
          .order('created_at', ascending: false)
          .range(from, to);

      final newPosts = (response as List)
          .map((json) => PostModel.fromJson(json as Map<String, dynamic>))
          .toList();

      if (newPosts.length < _pageSize) {
        hasMore = false;
      }

      posts.addAll(newPosts);
      _currentPage++;
    } catch (e) {
      errorMessage = 'Failed to load posts. Please try again.';
    }

    isLoading = false;
    isLoadingMore = false;
    notifyListeners();
  }

  // -------------------------------
  // FETCH SINGLE POST (for detail view)
  // -------------------------------
  Future<void> fetchPostById(String postId) async {
    isLoadingCurrentPost = true;
    errorMessage = null;
    currentPost = null;
    notifyListeners();

    try {
      final response = await _supabase
          .from('posts')
          .select('*, post_images(*), profiles(name, avatar_url)')
          .eq('id', postId)
          .single();

      currentPost = PostModel.fromJson(response);
    } catch (e) {
      errorMessage = 'Failed to load post.';
    }

    isLoadingCurrentPost = false;
    notifyListeners();
  }

  // -------------------------------
  // CREATE POST
  // -------------------------------
  Future<bool> createPost({
    required String title,
    required String content,
    required List<Uint8List> imageBytesList,
  }) async {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      errorMessage = 'You must be logged in to create a post.';
      notifyListeners();
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      // 1. Insert the post row
      final postResponse = await _supabase
          .from('posts')
          .insert({'user_id': userId, 'title': title, 'content': content})
          .select()
          .single();

      final postId = postResponse['id'] as String;

      // 2. Upload each image to storage, then insert a post_images row
      for (final bytes in imageBytesList) {
        final imageUrl = await _uploadImage(
          bucket: 'post-images',
          bytes: bytes,
          folder: postId,
        );

        await _supabase.from('post_images').insert({
          'post_id': postId,
          'image_url': imageUrl,
        });
      }

      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Failed to create post. Please try again.';
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // -------------------------------
  // UPDATE POST (title/content + add/remove images)
  // -------------------------------
  Future<bool> updatePost({
    required String postId,
    required String title,
    required String content,
    required List<Uint8List> newImageBytesList,
    required List<String> imageUrlsToDelete,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      // 1. Update post fields
      await _supabase
          .from('posts')
          .update({'title': title, 'content': content})
          .eq('id', postId);

      // 2. Delete removed images (storage + db row)
      for (final url in imageUrlsToDelete) {
        await _deleteImageByUrl(bucket: 'post-images', url: url);
        await _supabase.from('post_images').delete().eq('image_url', url);
      }

      // 3. Upload and add new images
      for (final bytes in newImageBytesList) {
        final imageUrl = await _uploadImage(
          bucket: 'post-images',
          bytes: bytes,
          folder: postId,
        );

        await _supabase.from('post_images').insert({
          'post_id': postId,
          'image_url': imageUrl,
        });
      }

      isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Failed to update post. Please try again.';
      isLoading = false;
      notifyListeners();
      return false;
    }
  }

  // -------------------------------
  // DELETE POST
  // -------------------------------
  Future<bool> deletePost(String postId, List<String> imageUrls) async {
    try {
      // Delete images from storage first
      for (final url in imageUrls) {
        await _deleteImageByUrl(bucket: 'post-images', url: url);
      }

      // Deleting the post row cascades to post_images and comments (FK on delete cascade)
      await _supabase.from('posts').delete().eq('id', postId);

      posts.removeWhere((p) => p.id == postId);
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = 'Failed to delete post.';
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
    // Extract the storage path from the public URL
    final marker = '/object/public/$bucket/';
    final idx = url.indexOf(marker);
    if (idx == -1) return;
    final path = url.substring(idx + marker.length);

    await _supabase.storage.from(bucket).remove([path]);
  }
}
