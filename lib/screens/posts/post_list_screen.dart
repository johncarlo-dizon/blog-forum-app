import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/post_provider.dart';
import '../../providers/profile_provider.dart';
import '../../widgets/post_card.dart';

class PostListScreen extends StatefulWidget {
  const PostListScreen({super.key});

  @override
  State<PostListScreen> createState() => _PostListScreenState();
}

class _PostListScreenState extends State<PostListScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PostProvider>().fetchPosts(refresh: true);
      if (context.read<AuthProvider>().isLoggedIn) {
        context.read<ProfileProvider>().fetchProfile();
      }
    });

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<PostProvider>().fetchPosts();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final postProvider = context.watch<PostProvider>();
    final profileProvider = context.watch<ProfileProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Blog Forum'),
        actions: [
          if (authProvider.isLoggedIn) ...[
            IconButton(
              icon: CircleAvatar(
                radius: 14,
                backgroundImage: profileProvider.profile?.avatarUrl != null
                    ? NetworkImage(profileProvider.profile!.avatarUrl!)
                    : null,
                child: profileProvider.profile?.avatarUrl == null
                    ? const Icon(Icons.person, size: 16)
                    : null,
              ),
              onPressed: () => context.push('/profile'),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => authProvider.logout(),
            ),
          ] else
            TextButton(
              onPressed: () => context.go('/login'),
              child: const Text('Login'),
            ),
        ],
      ),
      floatingActionButton: authProvider.isLoggedIn
          ? FloatingActionButton(
              onPressed: () => context.push('/post/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () => postProvider.fetchPosts(refresh: true),
        child: _buildBody(postProvider),
      ),
    );
  }

  Widget _buildBody(PostProvider postProvider) {
    if (postProvider.isLoading && postProvider.posts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (postProvider.errorMessage != null && postProvider.posts.isEmpty) {
      return Center(child: Text(postProvider.errorMessage!));
    }

    if (postProvider.posts.isEmpty) {
      return const Center(child: Text('No posts yet. Be the first to post!'));
    }

    return ListView.builder(
      controller: _scrollController,
      itemCount: postProvider.posts.length + (postProvider.hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= postProvider.posts.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return PostCard(post: postProvider.posts[index]);
      },
    );
  }
}
