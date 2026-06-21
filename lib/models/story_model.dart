import 'package:cloud_firestore/cloud_firestore.dart';

class StoryModel {
  final String id;
  final String userId;
  final String prompt; // Yeh ab "theme/idea" + image descriptions ka combination ho sakta hai
  final String generatedStory;
  final DateTime createdAt;
  final List<String>? imageUrls; // NAYI FIELD: Firebase Storage URLs ki list (optional)
  String? audioUrl;

  StoryModel({
    required this.id,
    required this.userId,
    required this.prompt,
    required this.generatedStory,
    required this.createdAt,
    this.imageUrls, // Constructor mein add karein
    this.audioUrl,
  });

  factory StoryModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot, SnapshotOptions? options) {
    final data = snapshot.data();
    // imageUrls ko List<dynamic> se List<String> mein cast karna zaroori hai
    List<String>? urls;
    if (data?['imageUrls'] != null && data?['imageUrls'] is List) {
      urls = List<String>.from(data?['imageUrls'] as List);
    }

    return StoryModel(
      id: snapshot.id,
      userId: data?['userId'] as String? ?? '',
      prompt: data?['prompt'] as String? ?? '',
      generatedStory: data?['generatedStory'] as String? ?? '',
      createdAt: (data?['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      imageUrls: urls, // Yahan set karein
      audioUrl: data?['audioUrl'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'prompt': prompt,
      'generatedStory': generatedStory,
      'createdAt': Timestamp.fromDate(createdAt),
      if (imageUrls != null && imageUrls!.isNotEmpty) 'imageUrls': imageUrls, // Sirf tab add karein jab hon
      if (audioUrl != null) 'audioUrl': audioUrl,
    };
  }

  // Optional: copyWith method (agar zaroorat ho)
  StoryModel copyWith({
    String? id,
    String? userId,
    String? prompt,
    String? generatedStory,
    DateTime? createdAt,
    List<String>? imageUrls, // Nullable list for copyWith
    bool clearImageUrls = false, // Flag to explicitly set imageUrls to null
    String? audioUrl,
    bool clearAudioUrl = false, // Flag to explicitly set audioUrl to null

  }) {
    return StoryModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      prompt: prompt ?? this.prompt,
      generatedStory: generatedStory ?? this.generatedStory,
      createdAt: createdAt ?? this.createdAt,
      imageUrls: clearImageUrls ? null : (imageUrls ?? this.imageUrls),
      audioUrl: clearAudioUrl ? null : (audioUrl ?? this.audioUrl),
    );
  }
}