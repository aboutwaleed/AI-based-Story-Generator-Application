import 'package:flutter/material.dart';
import 'package:ai_story_generator/models/story_model.dart';
// File name convention ke mutabiq edit_story_screen.dart hona chahiye
import 'package:ai_story_generator/screens/edit_story_screen.dart'; // Ensure correct import name
import 'package:ai_story_generator/services/audio_service.dart';

class StoryDetailScreen extends StatefulWidget {
  final StoryModel story;

  const StoryDetailScreen({super.key, required this.story});

  @override
  State<StoryDetailScreen> createState() => _StoryDetailScreenState();
}

class _StoryDetailScreenState extends State<StoryDetailScreen> {
  late StoryModel _currentStory; // Isko hum edit ke baad update karenge
  late AudioService _audioService;
  TtsState _ttsState = TtsState.stopped;

  @override
  void initState() {
    super.initState();
    _currentStory = widget.story;
    _audioService = AudioService(onStateChanged: (TtsState state) {
      if (mounted) {
        setState(() {
          _ttsState = state;
        });
      }
    });
    debugPrint("StoryDetailScreen: Displaying story ID: ${_currentStory.id}");
    debugPrint("StoryDetailScreen: Has ${ _currentStory.imageUrls?.length ?? 0} image URLs.");
  }

  @override
  void dispose() {
    _audioService.stop();
    super.dispose();
  }

  Future<void> _navigateToEditScreen(BuildContext context) async {
    final StoryModel? updatedStoryFromEdit = await Navigator.push<StoryModel>(
      context,
      MaterialPageRoute(
        builder: (context) => EditStoryScreen(storyToEdit: _currentStory),
      ),
    );

    if (updatedStoryFromEdit != null && mounted) {
      setState(() {
        _currentStory = updatedStoryFromEdit; // Update local state with edited story
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Story details have been successfully updated!'),
          backgroundColor: Colors.blueAccent, // Ya theme.colorScheme.primary
          duration: Duration(seconds: 2),
        ),
      );
      debugPrint("StoryDetailScreen: Story updated. New prompt preview: ${_currentStory.prompt.substring(0, _currentStory.prompt.length > 20 ? 20 : _currentStory.prompt.length)}...");
    }
  }

  void _playOrStopStory() {
    if (_currentStory.generatedStory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There is no story content to play.')),
      );
      return;
    }
    if (_ttsState == TtsState.playing) {
      _audioService.stop();
    } else {
      _audioService.speak(_currentStory.generatedStory);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool hasImages = _currentStory.imageUrls != null && _currentStory.imageUrls!.isNotEmpty;

    String appBarTitleText = _currentStory.prompt.isNotEmpty
        ? _currentStory.prompt
        : (hasImages ? 'Image-based Story' : 'Story Detail');
    if (appBarTitleText.length > 25) {
        appBarTitleText = '${appBarTitleText.substring(0, 22)}...';
    }


    return Scaffold(
      appBar: AppBar(
        title: Text(appBarTitleText, overflow: TextOverflow.ellipsis),
        // backgroundColor: theme.colorScheme.inversePrimary, // Globally set
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_outlined),
            tooltip: 'Edit Story',
            onPressed: () => _navigateToEditScreen(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // --- Display Image Thumbnails (agar story image-based hai) ---
            if (hasImages) ...[
              Text(
                'Based on Images:',
                style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.secondary, // Different color for emphasis
                    ),
              ),
              const SizedBox(height: 10.0),
              SizedBox(
                height: 110, // Thumbnails ki height
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _currentStory.imageUrls!.length,
                  itemBuilder: (context, index) {
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(right: 10.0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.network(
                          _currentStory.imageUrls![index],
                          width: 100,
                          height: 100,
                          fit: BoxFit.cover,
                          loadingBuilder: (ctx, child, progress) => progress == null 
                              ? child 
                              : Container(width:100, height:100, color: Colors.grey[200], child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
                          errorBuilder: (ctx, err, stack) => Container(width: 100, height: 100, color: Colors.grey[300], child: const Icon(Icons.error_outline, color: Colors.redAccent, size: 30)),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24.0), // Images aur prompt ke darmiyan space
            ],

            // --- Prompt Section ---
            Text(
              hasImages ? 'Prompt/Theme from Images:' : 'Your Prompt:', // Title change karein agar images hain
              style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
            ),
            const SizedBox(height: 10.0),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: theme.colorScheme.outlineVariant.withOpacity(0.5))
              ),
              child: SelectableText(
                _currentStory.prompt.isNotEmpty ? _currentStory.prompt : "No prompt was provided for this story.",
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.6, fontSize: 16),
              ),
            ),
            const SizedBox(height: 28.0),

            // --- Generated Story Section ---
            Text(
              'Generated Story:',
              style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
            ),
            const SizedBox(height: 10.0),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLowest, // Consistent background
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: theme.colorScheme.outlineVariant.withOpacity(0.5))
              ),
              child: SelectableText(
                _currentStory.generatedStory.isNotEmpty ? _currentStory.generatedStory : "The story content is empty.",
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.6, fontSize: 16.5), // Slightly larger font
              ),
            ),
            const SizedBox(height: 36.0),
            
            // --- Play Audio Button ---
            Center( // Center the button
              child: ElevatedButton.icon(
                icon: Icon(
                  _ttsState == TtsState.playing ? Icons.stop_circle_outlined : Icons.play_circle_outline, 
                  size: 22
                ),
                label: Text(_ttsState == TtsState.playing ? 'Stop Audio' : 'Play Story Audio'),
                onPressed: _playOrStopStory,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  backgroundColor: _ttsState == TtsState.playing 
                                    ? theme.colorScheme.errorContainer // Stop ke liye different color
                                    : theme.colorScheme.primary,
                  foregroundColor: _ttsState == TtsState.playing 
                                    ? theme.colorScheme.onErrorContainer
                                    : theme.colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))
                ),
              ),
            ),
             const SizedBox(height: 20.0), // Extra padding at the bottom
          ],
        ),
      ),
    );
  }
}