import 'dart:io'; // File ke liye
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart'; // User ID ke liye
import 'package:flutter/foundation.dart'; // debugPrint ke liye
import 'package:path/path.dart' as path; // File extension ke liye
import 'package:image_picker/image_picker.dart';

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Method to upload a single image file and return its download URL
  // Takes XFile as input (from image_picker)
  Future<String?> uploadImage(XFile imageXFile) async {
    final User? currentUser = _auth.currentUser;
    if (currentUser == null) {
      debugPrint("StorageService: User not logged in. Cannot upload image.");
      return null;
    }

    try {
      File imageFile = File(imageXFile.path); // XFile ko File mein convert karein
      String fileName = '${currentUser.uid}_${DateTime.now().millisecondsSinceEpoch}${path.extension(imageFile.path)}';
      // File path: user_images/USER_ID/IMAGE_NAME.jpg
      // Isse har user ki images alag folder mein save hongi

      Reference storageRef = _storage.ref().child('user_story_images/${currentUser.uid}/$fileName');

      debugPrint("StorageService: Uploading image: $fileName to path: ${storageRef.fullPath}");

      UploadTask uploadTask = storageRef.putFile(imageFile);

      // Upload progress sunne ke liye (optional)
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        debugPrint('StorageService: Upload progress: ${(snapshot.bytesTransferred / snapshot.totalBytes) * 100} %');
      }, onError: (e) {
        debugPrint('StorageService: Error during upload stream: $e');
      });

      TaskSnapshot snapshot = await uploadTask; // Upload complete hone ka intezar
      
      if (snapshot.state == TaskState.success) {
        final String downloadUrl = await snapshot.ref.getDownloadURL();
        debugPrint("StorageService: Image uploaded successfully. Download URL: $downloadUrl");
        return downloadUrl;
      } else {
        debugPrint("StorageService: Image upload failed. State: ${snapshot.state}");
        return null;
      }
    } on FirebaseException catch (e) {
      debugPrint("StorageService: FirebaseException during image upload: ${e.code} - ${e.message}");
      return null;
    } catch (e) {
      debugPrint("StorageService: Unexpected error during image upload: $e");
      return null;
    }
  }

  // Method to upload multiple images and return a list of their download URLs
  Future<List<String>> uploadMultipleImages(List<XFile> images) async {
    List<String> downloadUrls = [];
    if (_auth.currentUser == null) {
      debugPrint("StorageService: User not logged in. Cannot upload multiple images.");
      return downloadUrls; // Empty list
    }

    debugPrint("StorageService: Attempting to upload ${images.length} images.");
    for (XFile imageXFile in images) {
      // Har image ko ek ek karke upload karein
      // Aap Future.wait bhi istemal kar sakte hain parallel uploads ke liye,
      // lekin serial uploads debugging ke liye aasan hain shuru mein.
      String? url = await uploadImage(imageXFile);
      if (url != null) {
        downloadUrls.add(url);
      } else {
        // Agar koi image upload fail ho, toh aap decide kar sakte hain ke kya karna hai
        // Abhi ke liye, hum usko skip kar denge aur baaqi upload karte rahenge
        debugPrint("StorageService: Failed to upload one of the images (${imageXFile.name}), skipping.");
      }
    }
    debugPrint("StorageService: Finished uploading multiple images. ${downloadUrls.length} of ${images.length} uploaded successfully.");
    return downloadUrls;
  }
}