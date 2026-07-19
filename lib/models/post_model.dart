class PostModel {
  final String id;
  final String userId;
  final String title;
  final String content;
  final DateTime createdAt;
  final List<String> imageUrls;

  // Joined from profiles table, nullable in case profile fetch fails
  final String? authorName;
  final String? authorAvatarUrl;

  PostModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.imageUrls,
    this.authorName,
    this.authorAvatarUrl,
  });

  factory PostModel.fromJson(Map<String, dynamic> json) {
    // post_images comes back as a list of {id, image_url, ...} from the join
    final imagesJson = json['post_images'] as List<dynamic>? ?? [];
    final urls = imagesJson.map((img) => img['image_url'] as String).toList();

    // profiles comes back as a nested object from the join
    final profile = json['profiles'] as Map<String, dynamic>?;

    return PostModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      imageUrls: urls,
      authorName: profile?['name'] as String?,
      authorAvatarUrl: profile?['avatar_url'] as String?,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {'user_id': userId, 'title': title, 'content': content};
  }
}
