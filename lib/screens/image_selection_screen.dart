import 'dart:io'; // File ke liye
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ai_story_generator/services/storage_service.dart';
import 'package:ai_story_generator/services/openai_service.dart';
import 'package:ai_story_generator/screens/image_story_result_screen.dart'; // Result screen

class ImageSelectionScreen extends StatefulWidget {
  const ImageSelectionScreen({super.key});

  @override
  State<ImageSelectionScreen> createState() => _ImageSelectionScreenState();
}

class _ImageSelectionScreenState extends State<ImageSelectionScreen> {
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _selectedImages = [];
  bool _isProcessing = false; // Combined loading state for upload & story gen

  final StorageService _storageService = StorageService();
  final OpenAIService _openAIService = OpenAIService(); // OpenAIService ka instance

  final TextEditingController _optionalTextPromptController = TextEditingController(); // Optional text prompt ke liye

  @override
  void dispose() {
    _optionalTextPromptController.dispose();
    super.dispose();
  }

  Future<void> _pickMultipleImages() async {
    if (_isProcessing) return; // Agar pehle se process ho raha hai toh kuch na karein
    try {
      // User se multiple images select karwayein
      final List<XFile> pickedFiles = await _picker.pickMultiImage(
        imageQuality: 75, // Image quality ko thora compress karein (0-100)
      );

      if (pickedFiles.isNotEmpty) {
        // Check karein ke total selected images 10 se zyada na hon
        int totalAfterAdding = _selectedImages.length + pickedFiles.length;
        if (totalAfterAdding > 10) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('You can select a maximum of 10 images in total.')),
            );
          }
          // Agar limit se zyada ho, toh sirf utni add karein jitni jagah hai
          int remainingSlots = 10 - _selectedImages.length;
          if (remainingSlots > 0) {
            setState(() {
              _selectedImages.addAll(pickedFiles.take(remainingSlots));
            });
          }
        } else {
          setState(() {
            _selectedImages.addAll(pickedFiles);
          });
        }
        debugPrint("ImageSelectionScreen: ${_selectedImages.length} images currently selected.");
      }
    } catch (e) {
      debugPrint("ImageSelectionScreen: Image picking error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking images: ${e.toString()}')),
        );
      }
    }
  }

  // Method to remove a selected image from the list
  void _removeImage(int index) {
    if (index >= 0 && index < _selectedImages.length) {
      setState(() {
        _selectedImages.removeAt(index);
        debugPrint("ImageSelectionScreen: Image at index $index removed. ${_selectedImages.length} images remaining.");
      });
    }
  }

  // Method to upload images and then generate story
  Future<void> _proceedToGenerateStoryFromImages() async {
    final String currentTextPrompt = _optionalTextPromptController.text.trim();
    // Kam se kam ek image ya text prompt hona chahiye
    if (_selectedImages.isEmpty && currentTextPrompt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one image or enter a text prompt.')),
      );
      return;
    }

    if (mounted) setState(() => _isProcessing = true);
    debugPrint("ImageSelectionScreen: Processing started... Optional text: '$currentTextPrompt', Images selected: ${_selectedImages.length}");

    List<String> uploadedImageUrls = []; // Uploaded URLs yahan store honge
    String? generatedStory;
    String? overallErrorMessage;

    try {
      // Step 1: Images upload karein (agar select ki hain)
      if (_selectedImages.isNotEmpty) {
        debugPrint("ImageSelectionScreen: Uploading ${_selectedImages.length} images to Firebase Storage...");
        uploadedImageUrls = await _storageService.uploadMultipleImages(_selectedImages);
        if (!mounted) return; // Agar widget dispose ho gaya toh aage na barhein

        if (uploadedImageUrls.length != _selectedImages.length) {
          // Agar saari images upload nahin hueen
          overallErrorMessage = "Some images failed to upload. Proceeding with ${uploadedImageUrls.length} successfully uploaded images.";
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(overallErrorMessage), backgroundColor: Colors.orangeAccent),
          );
          // Agar koi bhi image upload nahin hui aur text prompt bhi khali hai, toh error
          if (uploadedImageUrls.isEmpty && currentTextPrompt.isEmpty) {
             throw Exception("No images were successfully uploaded and no text prompt was provided.");
          }
        } else {
          debugPrint("ImageSelectionScreen: All ${_selectedImages.length} images uploaded successfully.");
        }
      }

      // Step 2: Story generate karein (image URLs aur optional text prompt ke saath)
      debugPrint("ImageSelectionScreen: Calling OpenAIService to generate story using ${uploadedImageUrls.length} image URLs and text prompt: '$currentTextPrompt'");
      generatedStory = await _openAIService.generateStory(
        imageUrls: uploadedImageUrls, // Yeh empty list ho sakti hai agar koi image select/upload nahin hui
        textPrompt: currentTextPrompt, // Yeh empty string ho sakti hai
      );

      if (!mounted) return;

      debugPrint("ImageSelectionScreen: Story generated by AI (first 100 chars): ${generatedStory.substring(0, (generatedStory.length ?? 0) > 100 ? 100 : (generatedStory.length ?? 0))}...");
      
      // Generate hui story aur image URLs ko result screen pe bhejein
      Navigator.pushReplacement( // pushReplacement taake user back karke is screen pe na aaye
        context,
        MaterialPageRoute(
          builder: (context) => ImageStoryResultScreen(
            generatedStory: generatedStory ?? "Could not generate a story at this time. Please try again.", // Null check
            originalPrompt: currentTextPrompt.isNotEmpty ? currentTextPrompt : null,
            imageUrlsForDisplay: uploadedImageUrls, // Firebase Storage URLs pass karein
            // imageSourcesArePaths: false, // Yeh flag ab itna zaroori nahin agar ImageStoryResultScreen hamesha URLs hi expect kar rahi hai
          ),
        ),
      );

    } catch (e) {
      debugPrint("ImageSelectionScreen: Error in _proceedToGenerateStoryFromImages: $e");
      overallErrorMessage = e.toString().replaceFirst("Exception: ", "");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $overallErrorMessage'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text("Create Story from Media"),
        backgroundColor: theme.colorScheme.inversePrimary,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 8.0),
            child: OutlinedButton.icon(
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Add Images from Gallery'),
                onPressed: _isProcessing ? null : _pickMultipleImages,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  side: BorderSide(color: theme.colorScheme.primary, width: 1.5),
                  foregroundColor: theme.colorScheme.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              controller: _optionalTextPromptController,
              enabled: !_isProcessing,
              decoration: InputDecoration(
                labelText: 'Optional: Add a theme or idea',
                hintText: 'e.g., Our adventurous trip to the mountains...',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.text_fields_outlined),
              ),
              maxLines: 2,
            ),
          ),
          if (_selectedImages.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
              child: Text(
                "Selected: ${_selectedImages.length} (Max 10)",
                style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: _selectedImages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.image_search_rounded, size: 60, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            'No images selected yet.\nTap "Add Images" to choose photos for your story.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3, // Number of columns
                      crossAxisSpacing: 10, // Horizontal space between items
                      mainAxisSpacing: 10, // Vertical space between items
                    ),
                    itemCount: _selectedImages.length,
                    itemBuilder: (context, index) {
                      return Hero( // Optional: for smooth transitions if you tap to view image larger
                        tag: 'image_preview_selection_$index', // Unique tag
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: theme.dividerColor.withOpacity(0.5), width: 1)
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(11.0),
                                  child: Image.file(
                                    File(_selectedImages[index].path), // Display image from local file path
                                    fit: BoxFit.cover, // Cover the entire cell
                                    errorBuilder: (context, error, stackTrace) => 
                                        const Center(child: Icon(Icons.broken_image_outlined, color: Colors.redAccent, size: 30)),
                                  ),
                                ),
                              ),
                            ),
                            Positioned( // Remove button
                              top: 4,
                              right: 4,
                              child: Material( // For InkWell splash effect
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _isProcessing ? null : () => _removeImage(index),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.65),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close_rounded, color: Colors.white, size: 18),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          // Show proceed button only if there's something to process
          if (_selectedImages.isNotEmpty || _optionalTextPromptController.text.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 20.0), // Consistent padding
              child: _isProcessing 
              ? const Center(child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16.0), // Match button padding
                  child: CircularProgressIndicator(),
                ))
              : ElevatedButton.icon(
                  icon: const Icon(Icons.auto_fix_high_outlined),
                  label: const Text('Generate Story'),
                  onPressed: _proceedToGenerateStoryFromImages,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: theme.colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                  ),
                ),
            ),
        ],
      ),
    );
  }
}