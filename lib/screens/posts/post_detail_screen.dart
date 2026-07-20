import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../providers/comment_provider.dart';
import '../../widgets/comment_tile.dart';
import '../../widgets/image_picker_grid.dart';

class PostDetailScreen extends StatefulWidget {
  final String postId;
  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final _commentController = TextEditingController();
  List<Uint8List> _newCommentImages = [];
  int _imagePickerResetKey = 0;

  CommentProvider? _commentProvider; // add this

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PostProvider>().fetchPostById(widget.postId);
      context.read<CommentProvider>().fetchComments(widget.postId);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _commentProvider = context.read<CommentProvider>(); // capture safely here
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentProvider?.clear(); // use the saved reference, not context.read
    super.dispose();
  }

  Future<void> _handleAddComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty && _newCommentImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add some text or an image to comment')),
      );
      return;
    }

    final commentProvider = context.read<CommentProvider>();
    final success = await commentProvider.addComment(
      postId: widget.postId,
      content: content,
      imageBytesList: _newCommentImages,
    );

    if (success && mounted) {
      _commentController.clear();
      setState(() {
        _newCommentImages = [];
        _imagePickerResetKey++;
      });
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            commentProvider.errorMessage ?? 'Failed to add comment',
          ),
        ),
      );
    }
  }

  Future<void> _handleDeletePost() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text(
          'This will also delete all its comments. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final postProvider = context.read<PostProvider>();
    final post = postProvider.currentPost!;
    final success = await postProvider.deletePost(post.id, post.imageUrls);

    if (success && mounted) {
      await postProvider.fetchPosts(refresh: true);
      if (mounted) context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final postProvider = context.watch<PostProvider>();
    final commentProvider = context.watch<CommentProvider>();

    final post = postProvider.currentPost;
    final isOwner = post != null && authProvider.currentUser?.id == post.userId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Post'),
        actions: [
          if (isOwner) ...[
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => context.push('/post/${widget.postId}/edit'),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: _handleDeletePost,
            ),
          ],
        ],
      ),
      body: postProvider.isLoadingCurrentPost || post == null
          ? const Center(child: CircularProgressIndicator())
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Author row
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundImage: post.authorAvatarUrl != null
                                ? NetworkImage(post.authorAvatarUrl!)
                                : null,
                            child: post.authorAvatarUrl == null
                                ? const Icon(Icons.person)
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            post.authorName ?? 'Unknown',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          Text(
                            '${post.createdAt.month}/${post.createdAt.day}/${post.createdAt.year}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Title & content
                      Text(
                        post.title,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(post.content, style: const TextStyle(fontSize: 15)),

                      // Images
                      if (post.imageUrls.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Column(
                          children: [
                            for (final url in post.imageUrls)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(
                                    url,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],

                      const Divider(height: 40),

                      // Comments section
                      Text(
                        'Comments (${commentProvider.comments.length})',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (commentProvider.isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (commentProvider.comments.isEmpty)
                        Text(
                          'No comments yet.',
                          style: TextStyle(color: Colors.grey[600]),
                        )
                      else
                        Column(
                          children: [
                            for (final comment in commentProvider.comments)
                              CommentTile(comment: comment),
                          ],
                        ),

                      const SizedBox(height: 20),

                      // Add comment form (only if logged in)
                      if (authProvider.isLoggedIn) ...[
                        const Divider(),
                        const SizedBox(height: 8),
                        Text(
                          'Add a comment',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.grey[800],
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _commentController,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            hintText: 'Write a comment...',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ImagePickerGrid(
                          key: ValueKey(_imagePickerResetKey),
                          onNewImagesChanged: (images) =>
                              _newCommentImages = images,
                          onExistingImageRemoved: (_) {},
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FilledButton(
                            onPressed: commentProvider.isSubmitting
                                ? null
                                : _handleAddComment,
                            child: commentProvider.isSubmitting
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Post Comment'),
                          ),
                        ),
                      ] else
                        Text(
                          'Log in to leave a comment.',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
