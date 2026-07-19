import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/post_provider.dart';
import '../../widgets/image_picker_grid.dart';

class PostFormScreen extends StatefulWidget {
  final String? postId;
  const PostFormScreen({super.key, this.postId});

  bool get isEditing => postId != null;

  @override
  State<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends State<PostFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  List<Uint8List> _newImages = [];
  final List<String> _imagesToDelete = [];

  bool _isLoadingExisting = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEditing) {
      _loadExistingPost();
    }
  }

  Future<void> _loadExistingPost() async {
    setState(() => _isLoadingExisting = true);
    final postProvider = context.read<PostProvider>();
    await postProvider.fetchPostById(widget.postId!);

    final post = postProvider.currentPost;
    if (post != null && mounted) {
      _titleController.text = post.title;
      _contentController.text = post.content;
    }
    setState(() => _isLoadingExisting = false);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final postProvider = context.read<PostProvider>();
    bool success;

    if (widget.isEditing) {
      success = await postProvider.updatePost(
        postId: widget.postId!,
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        newImageBytesList: _newImages,
        imageUrlsToDelete: _imagesToDelete,
      );
    } else {
      success = await postProvider.createPost(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        imageBytesList: _newImages,
      );
    }

    if (success && mounted) {
      if (widget.isEditing) {
        await postProvider.fetchPostById(
          widget.postId!,
        ); // refresh currentPost first
        if (mounted) context.pop();
      } else {
        context.go('/');
      }
      postProvider.fetchPosts(
        refresh: true,
      ); // refresh the list in the background
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(postProvider.errorMessage ?? 'Something went wrong'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final postProvider = context.watch<PostProvider>();
    final existingImageUrls = widget.isEditing
        ? (postProvider.currentPost?.imageUrls ?? [])
        : <String>[];

    return Scaffold(
      appBar: AppBar(title: Text(widget.isEditing ? 'Edit Post' : 'New Post')),
      body: _isLoadingExisting
          ? const Center(child: CircularProgressIndicator())
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _titleController,
                          decoration: const InputDecoration(
                            labelText: 'Title',
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Title is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _contentController,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            labelText: 'Content',
                            border: OutlineInputBorder(),
                            alignLabelWithHint: true,
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Content is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Images',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        ImagePickerGrid(
                          existingImageUrls: existingImageUrls,
                          onNewImagesChanged: (images) {
                            _newImages = images;
                          },
                          onExistingImageRemoved: (url) {
                            _imagesToDelete.add(url);
                          },
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: postProvider.isLoading
                              ? null
                              : _handleSubmit,
                          child: postProvider.isLoading
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  widget.isEditing
                                      ? 'Update Post'
                                      : 'Create Post',
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
