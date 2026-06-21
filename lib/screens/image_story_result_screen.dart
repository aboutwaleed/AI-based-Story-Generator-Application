import 'package:flutter/material.dart';
import 'package:ai_story_generator/services/audio_service.dart';
import 'package:ai_story_generator/services/story_service.dart';
// import 'dart:io'; // Agar local file paths (XFile.path) display karne hon toh yeh zaroori hoga

class ImageStoryResultScreen extends StatefulWidget {
  final String generatedStory;
  final String? originalPrompt; // User ka optional text prompt
  final List<String> imageUrlsForDisplay; // YEH AB FIREBASE STORAGE URLS HONGE

  const ImageStoryResultScreen({
    super.key,
    required this.generatedStory,
    this.originalPrompt,
    required this.imageUrlsForDisplay, // Yeh ab Firebase Storage URLs receive karega
  });

  @override
  State<ImageStoryResultScreen> createState() => _ImageStoryResultScreenState();
}

class _ImageStoryResultScreenState extends State<ImageStoryResultScreen> {
  late AudioService _audioService;
  TtsState _ttsState = TtsState.stopped;
  bool _isSaving = false;
  final StoryService _storyService = StoryService();

  @override
  void initState() {
    super.initState();
    _audioService = AudioService(onStateChanged: (TtsState state) {
      if (mounted) setState(() => _ttsState = state);
    });
    debugPrint("ImageStoryResultScreen: Received ${widget.imageUrlsForDisplay.length} image URLs for display.");
  }

  @override
  void dispose() {
    _audioService.stop();
    super.dispose();
  }

  void _playOrStopStory() {
    if (widget.generatedStory.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No story content to play.')),
        );
      }
      return;
    }
    if (_ttsState == TtsState.playing) {
      _audioService.stop();
    } else {
      _audioService.speak(widget.generatedStory);
    }
  }

  Future<void> _saveStoryToFirestore() async {
    if (mounted) setState(() => _isSaving = true);

    // Prompt for saving: Hum user ka optional text prompt + "Story based on X images" jaisa kuch use kar sakte hain
    String storyPromptForSaving = widget.originalPrompt ?? "Story based on ${widget.imageUrlsForDisplay.length} image(s)";
    if (widget.originalPrompt != null && widget.originalPrompt!.isNotEmpty) {
        storyPromptForSaving = "Theme: \"${widget.originalPrompt}\" (Inspired by ${widget.imageUrlsForDisplay.length} image(s))";
    }


    final String? result = await _storyService.createStory(
      prompt: storyPromptForSaving,
      generatedStory: widget.generatedStory,
      imageUrls: widget.imageUrlsForDisplay, // <<< IMAGE URLS YAHAN PASS KIYE HAIN
    );

    if (!mounted) return;

    if (result == null) { // Success
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Story saved successfully to your collection!'), 
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
        ),
      );
      // Aap yahan user ko StoryListScreen pe navigate karwa sakte hain, ya Home pe
      // Example: Pop twice to go back to HomeScreen if ImageSelectionScreen was replaced
      // if (Navigator.canPop(context)) Navigator.pop(context); // Pop ImageStoryResultScreen
      // if (Navigator.canPop(context)) Navigator.pop(context); // Pop ImageSelectionScreen (if it was pushed with replacement)
      // Ya direct HomeScreen pe:
      // Navigator.of(context).popUntil((route) => route.isFirst); // Goes to the very first screen (usually AuthWrapper -> HomeScreen)


    } else { // Error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Failed to save story: $result'), 
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: Duration(seconds: 3),
        ),
      );
    }
    if (mounted) setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your AI Generated Story'),
        backgroundColor: theme.colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Display selected images as thumbnails from Firebase Storage URLs
            if (widget.imageUrlsForDisplay.isNotEmpty) ...[
              Text("Inspired by your images:", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              SizedBox(
                height: 110, // Thumbnails ki height thori barha di
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.imageUrlsForDisplay.length,
                  itemBuilder: (context, index) {
                    return Card( // Card look dega har image ko
                      elevation: 2,
                      margin: const EdgeInsets.only(right: 10.0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10), // Match card shape
                        child: Image.network(
                          widget.imageUrlsForDisplay[index], 
                          width: 100, 
                          height: 100, 
                          fit: BoxFit.cover,
                          loadingBuilder: (BuildContext context, Widget child, ImageChunkEvent? loadingProgress) {
                            if (loadingProgress == null) return child;
                            return Container(
                              width: 100,
                              height: 100,
                              color: Colors.grey[200],
                              child: Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.0,
                                  value: loadingProgress.expectedTotalBytes != null
                                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                      : null,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (BuildContext context, Object error, StackTrace? stackTrace) {
                            return Container(
                              width: 100, 
                              height: 100, 
                              color: Colors.grey[300], 
                              child: const Center(child: Icon(Icons.broken_image_outlined, color: Colors.redAccent, size: 30))
                            );
                          },
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24), // Thora zyada space
            ],

            if (widget.originalPrompt != null && widget.originalPrompt!.isNotEmpty) ...[
              Text("Your Theme/Idea:", style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(
                widget.originalPrompt!, 
                style: theme.textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic, color: theme.colorScheme.onSurfaceVariant)
              ),
              const SizedBox(height: 24),
            ],
            
            Text(
              "Generated Story:",
              style: theme.textTheme.headlineSmall?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity, // Poori width le
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLowest, // Light background
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.colorScheme.outlineVariant.withOpacity(0.7))
              ),
              child: SelectableText(
                widget.generatedStory.isEmpty ? "No story was generated." : widget.generatedStory,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.65, fontSize: 16.5), // Thora bara font
              ),
            ),
            const SizedBox(height: 36), // Buttons se pehle space
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround, // Buttons ko space dega
              children: [
                Expanded( // Taake button text wrap ho sake agar lamba ho
                  child: ElevatedButton.icon(
                    icon: Icon(_ttsState == TtsState.playing ? Icons.stop_circle_outlined : Icons.play_circle_outline, size: 20),
                    label: Text(_ttsState == TtsState.playing ? 'Stop' : 'Play Audio'),
                    onPressed: _playOrStopStory,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                      backgroundColor: _ttsState == TtsState.playing 
                                        ? theme.colorScheme.secondaryContainer 
                                        : theme.colorScheme.tertiaryContainer, // Color change kiya
                      foregroundColor: _ttsState == TtsState.playing 
                                        ? theme.colorScheme.onSecondaryContainer
                                        : theme.colorScheme.onTertiaryContainer, // Color change kiya
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                    ),
                  ),
                ),
                const SizedBox(width: 16), // Buttons ke darmiyan space
                Expanded( // Taake button text wrap ho sake
                  child: _isSaving 
                    ? const Center(child: CircularProgressIndicator()) 
                    : ElevatedButton.icon(
                        icon: const Icon(Icons.save_alt_outlined, size: 20),
                        label: const Text('Save Story'),
                        onPressed: _saveStoryToFirestore,
                        style: ElevatedButton.styleFrom(
                           padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                           textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                           backgroundColor: theme.colorScheme.primary,
                           foregroundColor: theme.colorScheme.onPrimary,
                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                        ),
                      ),
                ),
              ],
            ),
             const SizedBox(height: 20), // Neeche thora space
          ],
        ),
      ),
    );
  }
}