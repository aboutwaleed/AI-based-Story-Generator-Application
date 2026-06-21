import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart'; // User class ke liye
import 'package:ai_story_generator/services/auth_service.dart';
import 'package:ai_story_generator/screens/image_selection_screen.dart';
import 'package:ai_story_generator/screens/story_list_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  late final List<Widget> _widgetOptions;

  // Aapke logo ka path - Isko apne actual path se replace karein
  // Ensure this asset is declared in pubspec.yaml
  final String _appLogoPath = 'lib/assets/images/logo.png'; // EXAMPLE PATH

  @override
  void initState() {
    super.initState();
    _widgetOptions = <Widget>[
      const CreateStoryTab(),
      const StoryListScreen(),
      const ProfileTab(),
    ];
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  // Helper method to get the title text for the AppBar
  String _getAppBarTitleText(int index) {
    // Home tab (index 0) pe hamesha "Narratify" dikhayenge
    // Baaqi tabs pe unka naam
    switch (index) {
      case 0:
        return 'Narratify';
      case 1:
        return 'My Stories';
      case 2:
        return 'Profile';
      default:
        return 'Narratify'; // Fallback title
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final bool isHomeTab = _selectedIndex == 0; // Check if it's the first tab (Create/Home)

    return Scaffold(
      appBar: AppBar(
        // LEADING WIDGET (Top-Left) - Logo sirf Home tab pe dikhayein
        leading: isHomeTab
            ? Padding(
                // Padding taake logo bilkul edge se na shuru ho
                padding: const EdgeInsets.only(left: 12.0, top: 8.0, bottom: 8.0, right: 4.0), 
                child: Image.asset(
                  _appLogoPath,
                  // Height AppBar ki default height (56) se thori kam rakhein padding ke baad
                  // Example: 56 (kToolbarHeight) - 16 (total vertical padding) = 40
                  // Aap isko adjust kar sakte hain.
                  height: 36.0, // Proper size for an AppBar icon/logo
                  fit: BoxFit.contain, // Aspect ratio maintain karega
                  errorBuilder: (context, error, stackTrace) {
                    // Agar logo load na ho, toh ek default icon dikhayein
                    return Icon(
                      Icons.auto_stories_rounded, // Fallback icon
                      color: theme.appBarTheme.iconTheme?.color ?? theme.colorScheme.onPrimaryContainer, // Theme se color lein
                      size: 28, // Fallback icon ka size
                    );
                  },
                ),
              )
            : null, // Doosre tabs ke liye leading (back button agar ho) default rahega

        // TITLE (Center mein)
        title: Text(
          _getAppBarTitleText(_selectedIndex),
          // style: theme.appBarTheme.titleTextStyle, // Yeh globally main.dart mein set hai
        ),
        centerTitle: true, // Title ko hamesha center mein rakhega

        // Agar AppBarTheme globally set hai main.dart mein (transparent background, text style, etc.),
        // toh yahan alag se set karne ki zaroorat nahin.
        // Example:
        // backgroundColor: Colors.transparent, (agar main.dart mein AppBarTheme set nahin)
        // elevation: 0, (agar main.dart mein AppBarTheme set nahin)
      ),
      body: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeInOut,
          switchOutCurve: Curves.easeInOut,
          transitionBuilder: (Widget child, Animation<double> animation) {
            return FadeTransition(opacity: animation, child: child);
          },
          child: KeyedSubtree(
            key: ValueKey<int>(_selectedIndex),
            child: _widgetOptions.elementAt(_selectedIndex),
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.auto_awesome_motion_outlined), // Icon change kiya tha
            activeIcon: Icon(Icons.auto_awesome_motion),
            label: 'Create', // Label change kiya tha
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt_outlined),
            activeIcon: Icon(Icons.list_alt),
            label: 'My Stories',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: theme.colorScheme.primary,
        unselectedItemColor: Colors.grey[600],
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        elevation: 8.0,
      ),
    );
  }
}

// --- CreateStoryTab Widget ---
class CreateStoryTab extends StatelessWidget {
  const CreateStoryTab({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.auto_awesome_motion_outlined, size: 100, color: theme.colorScheme.primary),
            const SizedBox(height: 24),
            Text(
              'Unleash Your Imagination!',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Select your images and add an optional theme to begin crafting your unique AI-generated story.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              icon: const Icon(Icons.photo_album_outlined),
              label: const Text('Start with Images'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ImageSelectionScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- ProfileTab Widget ---
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthService authService = AuthService();
    final User? currentUser = authService.currentUser;
    final ThemeData theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 20),
          CircleAvatar(
            radius: 50,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Icon(Icons.person_rounded, size: 60, color: theme.colorScheme.onPrimaryContainer),
          ),
          const SizedBox(height: 16),
          if (currentUser != null && currentUser.email != null)
            SelectableText(
              currentUser.email!,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w500),
            ),
          const SizedBox(height: 8),
          Text(
            currentUser != null ? "Welcome, Storyteller!" : "Not Logged In",
            style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const Spacer(), 
          ElevatedButton.icon(
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Logout'),
            onPressed: () async {
              await authService.signOut();
            },
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 50),
              backgroundColor: theme.colorScheme.errorContainer,
              foregroundColor: theme.colorScheme.onErrorContainer,
              textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w500)
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}