import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:ai_story_generator/models/story_model.dart'; // Ensure this path is correct
import 'package:flutter/foundation.dart';

class StoryService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Helper method to get 'stories' collection with a type converter
  CollectionReference<StoryModel> _getStoriesCollection() {
    return _firestore.collection('stories').withConverter<StoryModel>(
          fromFirestore: StoryModel.fromFirestore, // Defined in your StoryModel
          toFirestore: (StoryModel story, _) => story.toFirestore(), // Defined in your StoryModel
        );
  }

  // CREATE: Save a new story
  Future<String?> createStory({
    required String prompt,
    required String generatedStory,
    List<String>? imageUrls, // <<< NAYA OPTIONAL PARAMETER ADD KIYA HAI
  }) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      debugPrint("StoryService (createStory): User not logged in. Cannot save story.");
      return "User not logged in. Please log in to save your story.";
    }

    final storiesCollection = _getStoriesCollection();
    final String newStoryId = storiesCollection.doc().id; // Generate ID beforehand

    final StoryModel newStory = StoryModel(
      id: newStoryId,
      userId: currentUser.uid,
      prompt: prompt,
      generatedStory: generatedStory,
      createdAt: DateTime.now(),
      imageUrls: imageUrls, // <<< IMAGEURLS KO STORYMODEL MEIN PASS KIYA HAI
      // audioUrl will be null by default
    );

    try {
      debugPrint("StoryService (createStory): Attempting to save story with ID: $newStoryId for user: ${currentUser.uid}. Image URLs count: ${imageUrls?.length ?? 0}");
      await storiesCollection.doc(newStoryId).set(newStory);
      debugPrint("StoryService (createStory): Story saved successfully (ID: $newStoryId).");
      return null; // Success
    } on FirebaseException catch (e) {
      debugPrint("StoryService (createStory): FirebaseException while saving - Code: ${e.code}, Message: ${e.message}");
      return "Error saving story (Code: ${e.code}): ${e.message ?? 'A database error occurred.'}";
    } catch (e) {
      debugPrint("StoryService (createStory): Unexpected error while saving: $e");
      return "An unexpected error occurred while saving the story.";
    }
  }

  // READ: Fetch all stories for the current user (as a Stream)
  // Yeh method waise hi rahega, kyunki StoryModel.fromFirestore imageUrls ko handle kar lega.
  Stream<List<StoryModel>> getUserStoriesStream() {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      debugPrint("StoryService (getUserStoriesStream): User not logged in. Returning empty stream.");
      return Stream.value([]);
    }
    debugPrint("StoryService (getUserStoriesStream): Setting up stream to fetch stories for user: ${currentUser.uid}");
    return _getStoriesCollection()
        .where('userId', isEqualTo: currentUser.uid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          debugPrint("StoryService (getUserStoriesStream): Stream update - Received ${snapshot.docs.length} stories for user ${currentUser.uid}.");
          return snapshot.docs.map((doc) => doc.data()).toList();
        })
        .handleError((error, stackTrace){
          debugPrint("StoryService (getUserStoriesStream): Error in stories stream for user ${currentUser.uid}: $error");
          debugPrint("   Stream Error StackTrace: $stackTrace");
          throw error;
        });
  }

  // UPDATE: Update only the content of an existing story
  // Is method ko bhi review kar sakte hain agar imageUrls ko bhi update karna ho,
  // lekin abhi ke liye yeh sirf generatedStory aur createdAt update kar raha hai.
  Future<String?> updateStoryContent(String storyId, String newGeneratedStory) async {
     final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      debugPrint("StoryService (updateStoryContent): User not logged in. Cannot update.");
      return "User not logged in.";
    }
    try {
      debugPrint("StoryService (updateStoryContent): Attempting to update story content for ID: $storyId");
      await _getStoriesCollection().doc(storyId).update({
        'generatedStory': newGeneratedStory,
        'createdAt': Timestamp.now(), // Reflects "last edited" time
      });
      debugPrint("StoryService (updateStoryContent): Story content updated successfully for ID: $storyId.");
      return null; // Success
    } on FirebaseException catch (e) {
      debugPrint("StoryService (updateStoryContent): FirebaseException while updating content - Code: ${e.code}, Message: ${e.message}");
      return "Error updating story (Code: ${e.code}): ${e.message ?? 'A database error occurred.'}";
    } catch (e) {
      debugPrint("StoryService (updateStoryContent): Unexpected error while updating content: $e");
      return "An unexpected error occurred while updating the story.";
    }
  }

  // UPDATE: Update the entire story (e.g., prompt, generated story, and potentially imageUrls)
  // Yeh method StoryModel leta hai, jismein imageUrls honge agar StoryModel update karte waqt set kiye gaye.
  Future<String?> updateFullStory(StoryModel storyToUpdate) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      debugPrint("StoryService (updateFullStory): User not logged in. Cannot update story.");
      return "User not logged in. Please log in to make changes.";
    }

    if (currentUser.uid != storyToUpdate.userId) {
      debugPrint("StoryService (updateFullStory): Authorization failed. User ${currentUser.uid} attempted to update story belonging to ${storyToUpdate.userId}.");
      return "You are not authorized to update this story.";
    }
    
    // storyToUpdate mein createdAt ko EditStoryScreen se DateTime.now() set karke bhejna chahiye
    // taake "last edited" time reflect ho. ImageUrls bhi storyToUpdate ka hissa honge.

    try {
      debugPrint("StoryService (updateFullStory): Attempting to update full story with ID: ${storyToUpdate.id} for user: ${currentUser.uid}. Image URLs count: ${storyToUpdate.imageUrls?.length ?? 0}");
      await _getStoriesCollection().doc(storyToUpdate.id).set(storyToUpdate);
      debugPrint("StoryService (updateFullStory): Full story updated successfully (ID: ${storyToUpdate.id}).");
      return null; // Success
    } on FirebaseException catch (e) {
      debugPrint("StoryService (updateFullStory): FirebaseException while updating full story - Code: ${e.code}, Message: ${e.message}");
      return "Error updating story (Code: ${e.code}): ${e.message ?? 'A database error occurred.'}";
    } catch (e) {
      debugPrint("StoryService (updateFullStory): Unexpected error while updating full story: $e");
      return "An unexpected error occurred while updating the story.";
    }
  }


  // DELETE: Delete a story
  // Yeh method waise hi rahega.
  Future<String?> deleteStory(String storyId) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      debugPrint("StoryService (deleteStory): User not logged in. Cannot delete.");
      return "User not logged in.";
    }
    try {
      debugPrint("StoryService (deleteStory): Attempting to delete story ID: $storyId");
      await _getStoriesCollection().doc(storyId).delete();
      debugPrint("StoryService (deleteStory): Story deleted successfully (ID: $storyId).");
      return null; // Success
    } on FirebaseException catch (e) {
      debugPrint("StoryService (deleteStory): FirebaseException while deleting - Code: ${e.code}, Message: ${e.message}");
      return "Error deleting story (Code: ${e.code}): ${e.message ?? 'A database error occurred.'}";
    } catch (e) {
      debugPrint("StoryService (deleteStory): Unexpected error while deleting: $e");
      return "An unexpected error occurred while deleting the story.";
    }
  }
}