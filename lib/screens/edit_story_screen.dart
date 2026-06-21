import 'package:flutter/material.dart';
import 'package:ai_story_generator/models/story_model.dart';    // Hamara StoryModel
import 'package:ai_story_generator/services/story_service.dart'; // Hamari StoryService

class EditStoryScreen extends StatefulWidget {
  final StoryModel storyToEdit; // Story jo edit karni hai

  const EditStoryScreen({super.key, required this.storyToEdit});

  @override
  State<EditStoryScreen> createState() => _EditStoryScreenState();
}

class _EditStoryScreenState extends State<EditStoryScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _promptController;
  late TextEditingController _generatedStoryController;
  final StoryService _storyService = StoryService();
  bool _isLoading = false;

  List<String>? _initialImageUrls; // Original image URLs ko store karne ke liye

  @override
  void initState() {
    super.initState();
    // Controllers ko initial values dein jo story se aa rahe hain
    _promptController = TextEditingController(text: widget.storyToEdit.prompt);
    _generatedStoryController = TextEditingController(text: widget.storyToEdit.generatedStory);
    _initialImageUrls = widget.storyToEdit.imageUrls; // Original image URLs store kar lein
    debugPrint("EditStoryScreen: Editing story ID: ${widget.storyToEdit.id}");
    debugPrint("EditStoryScreen: Initial image URLs count: ${_initialImageUrls?.length ?? 0}");

  }

  @override
  void dispose() {
    _promptController.dispose();
    _generatedStoryController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (!_formKey.currentState!.validate()) {
      return; // Agar form valid nahin toh kuch na karein
    }

    if(mounted) setState(() => _isLoading = true);

    // Ek naya StoryModel object banayein updated values ke saath
    final StoryModel updatedStory = StoryModel(
      id: widget.storyToEdit.id, // ID wohi rahega
      userId: widget.storyToEdit.userId, // UserID wohi rahega
      prompt: _promptController.text.trim(),
      generatedStory: _generatedStoryController.text.trim(),
      createdAt: DateTime.now(), // "Last edited" time ke taur pe update ho raha hai
      imageUrls: _initialImageUrls, // <<< ORIGINAL IMAGE URLS KO PRESERVE KIYA HAI
      audioUrl: widget.storyToEdit.audioUrl, // audioUrl abhi ke liye wohi
    );

    debugPrint("EditStoryScreen: Attempting to save changes for story ID: ${updatedStory.id}");
    debugPrint("   Updated prompt: ${updatedStory.prompt.substring(0, updatedStory.prompt.length > 20 ? 20: updatedStory.prompt.length)}...");
    debugPrint("   Updated story text: ${updatedStory.generatedStory.substring(0, updatedStory.generatedStory.length > 20 ? 20: updatedStory.generatedStory.length)}...");
    debugPrint("   Preserved image URLs count: ${updatedStory.imageUrls?.length ?? 0}");


    final String? result = await _storyService.updateFullStory(updatedStory);

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (result == null) { // Success
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Story updated successfully!'), 
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
        ),
      );
      // Updated story ko pichli screen (StoryDetailScreen) pe wapas bhej dein
      Navigator.pop(context, updatedStory); 
    } else { // Error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Failed to update story: $result'), 
            backgroundColor: Theme.of(context).colorScheme.error,
            duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context); // Theme ko access karein
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Your Story'),
        backgroundColor: theme.colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.save_alt_outlined),
            tooltip: 'Save Changes',
            onPressed: _isLoading ? null : _saveChanges, // Loading mein disable
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Optional: Agar image-based story hai, toh yahan thumbnails dikha sakte hain (read-only)
              if (_initialImageUrls != null && _initialImageUrls!.isNotEmpty) ...[
                Text(
                  'Original Images (Read-only):',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8.0),
                SizedBox(
                  height: 80, // Choti height
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _initialImageUrls!.length,
                    itemBuilder: (context, index) {
                      return Card(
                        margin: const EdgeInsets.only(right: 8.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8.0),
                          child: Image.network(
                            _initialImageUrls![index],
                            width: 70, height: 70, fit: BoxFit.cover,
                            loadingBuilder: (ctx, child, progress) => progress == null ? child : const Center(child: CircularProgressIndicator(strokeWidth: 1.5)),
                            errorBuilder: (ctx, err, stack) => Container(width: 70, height: 70, color: Colors.grey[200], child: const Icon(Icons.error_outline, size: 24)),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20.0),
              ],

              Text(
                'Edit Your Prompt/Theme:', // "Prompt" ka lafz zyada aam hai
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: 8.0),
              TextFormField(
                controller: _promptController,
                decoration: InputDecoration(
                  hintText: 'Update your prompt or story theme here...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0)),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerLowest,
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Prompt/theme cannot be empty.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24.0),
              Text(
                'Edit Your Generated Story:',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: 8.0),
              TextFormField(
                controller: _generatedStoryController,
                decoration: InputDecoration(
                  hintText: 'Modify the generated story content here...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.0)),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerLowest,
                ),
                maxLines: 12, // Story ke liye zyada lines
                 validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Story content cannot be empty.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 32.0),
              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save Changes'),
                      onPressed: _saveChanges,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16.0),
                        textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0))
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}