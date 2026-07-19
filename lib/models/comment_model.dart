class CommentModel {
  final String id;
  final String postId;
  final String userId;
  final String content;
  final DateTime createdAt;
  final List<String> imageUrls;

  final String? authorName;
  final String? authorAvatarUrl;

  CommentModel({
    required this.id,
    required this.postId,
    required this.userId,
    required this.content,
    required this.createdAt,
    required this.imageUrls,
    this.authorName,
    this.authorAvatarUrl,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    final imagesJson = json['comment_images'] as List<dynamic>? ?? [];
    final urls = imagesJson.map((img) => img['image_url'] as String).toList();

    final profile = json['profiles'] as Map<String, dynamic>?;

    return CommentModel(
      id: json['id'] as String,
      postId: json['post_id'] as String,
      userId: json['user_id'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      imageUrls: urls,
      authorName: profile?['name'] as String?,
      authorAvatarUrl: profile?['avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {'post_id': postId, 'user_id': userId, 'content': content};
  }
}
