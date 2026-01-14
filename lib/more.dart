import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
// import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'FocusOfTheDayScreen.dart';
import 'VerseOfTheDayScreen.dart';
import 'event.dart';
import 'profile.dart' as profile;
import 'settings.dart';
import 'notifications.dart';
import 'help.dart';
import 'badges.dart';
import 'training_records.dart';
import 'certificates_screen.dart';
import 'pdf_viewer_screen.dart';
import 'web_view_screen.dart';
import 'constants.dart';
import 'services/local_storage_service.dart';

extension WidgetExtension on Widget {
  Widget onTap(VoidCallback onTap) {
    return GestureDetector(onTap: onTap, child: this);
  }
}

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  _MoreScreenState createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  File? _profileImage;
  List<Map<String, dynamic>> _prayerFocusData = [];
  int _currentPrayerIndex = 0;
  late LocalStorageService _storageService;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    _storageService = await LocalStorageService.getInstance();
    await _loadProfileImage();
    await _loadPrayerFocusData();
  }

  Future<void> _loadPrayerFocusData() async {
    try {
      final cachedFocuses = _storageService.getFocuses();
      final currentIndex =
          _storageService.getData<int>('current_prayer_index') ?? 0;

      setState(() {
        _prayerFocusData = cachedFocuses;
        _currentPrayerIndex = currentIndex < cachedFocuses.length
            ? currentIndex
            : 0;
      });
    } catch (e) {
      // Handle error silently
    }
  }

  // Load profile image from SharedPreferences
  Future<void> _loadProfileImage() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail') ?? '';
    final imagePath = prefs.getString('${userEmail}_profile_image_path');
    if (imagePath != null && imagePath.isNotEmpty) {
      setState(() {
        _profileImage = File(imagePath);
      });
    }
  }

  // Function to share app
  void _shareApp() {
    Share.share(
      'Check out PAAM Digital Hub! Download the app now.\nhttps://play.google.com/store/apps/details?id=com.paamhub.app',
      subject: 'PAAM Digital Hub',
    );
  }

  // Function to open web page
  void _openWebPage(String url, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => WebViewScreen(url: url, title: title),
      ),
    );
  }

  // Function to request account deletion
  void _requestAccountDeletion() async {
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail') ?? '';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Account'),
        content: Text(
          'To delete your account, please send an email to support@paamintl.org with your account details.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final Uri emailUri = Uri(
                scheme: 'mailto',
                path: 'support@paamintl.org',
                query: 'subject=Account Deletion Request&body=I would like to request the deletion of my PAAM account.%0A%0AEmail: $userEmail',
              );
              if (await canLaunchUrl(emailUri)) {
                await launchUrl(emailUri);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            child: Text('Send Email', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Function to handle logout
  void _logout() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Logout"),
        content: const Text("Are you sure you want to logout?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('isLoggedIn', false);
              await prefs.remove('userEmail');
              await prefs.remove('userName');
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            child: const Text("Logout", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(
    String title,
    String subtitle,
    IconData icon,
    VoidCallback onTap, {
    Color? iconColor,
  }) {
    return ListTile(
      leading: Container(
        padding: EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (iconColor ?? primaryColor).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: iconColor ?? primaryColor, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black87),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
      ),
      trailing: Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      onTap: onTap,
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, color: Colors.grey[200]);
  }

  void _showComingSoonModal(String title, String description) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          padding: EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primaryColor.withOpacity(0.1), Colors.white],
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.rocket_launch, size: 48, color: primaryColor),
              ),
              SizedBox(height: 20),
              Text(
                'Coming Soon!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              SizedBox(height: 8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 12),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  height: 1.4,
                ),
              ),
              SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    padding: EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Got it!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('More'),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: Colors.black87,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Profile Header
            GestureDetector(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const profile.ProfileScreen(),
                  ),
                );
                _loadProfileImage();
              },
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundImage:
                          (_profileImage != null && _profileImage!.existsSync())
                          ? FileImage(_profileImage!)
                          : null,
                      child:
                          (_profileImage == null ||
                              !_profileImage!.existsSync())
                          ? const Icon(Icons.person, size: 35)
                          : null,
                    ),
                    SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Profile',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            'View and edit your profile',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                  ],
                ),
              ),
            ),

            Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quick Access Section
                  _buildSectionHeader('Quick Access'),
                  _buildSettingsCard([
                    _buildActionTile(
                      'My Certificates',
                      'View your earned certificates',
                      Icons.workspace_premium,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const CertificatesScreen()),
                        );
                      },
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Badges',
                      'View your achievements',
                      Icons.emoji_events,
                      () => _showComingSoonModal(
                        'Badges',
                        'View your achievements and milestones',
                      ),
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Training Records',
                      'Track your learning progress',
                      Icons.school,
                      () => _showComingSoonModal(
                        'Training Records',
                        'Track your learning progress and certificates',
                      ),
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Events',
                      'View upcoming and past events',
                      Icons.event,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => EventScreen()),
                        );
                      },
                    ),
                  ]),

                  SizedBox(height: 20),

                  // Daily Content Section
                  _buildSectionHeader('Daily Content'),
                  _buildSettingsCard([
                    _buildActionTile(
                      'Verse of the Day',
                      'Read today\'s scripture',
                      Icons.book,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VerseOfTheDayScreen(),
                          ),
                        );
                      },
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Focus of the Day',
                      'Today\'s prayer focus',
                      Icons.lightbulb,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FocusOfTheDayScreen(
                              prayerFocusData: _prayerFocusData,
                              currentIndex: _currentPrayerIndex,
                            ),
                          ),
                        );
                      },
                    ),
                  ]),

                  SizedBox(height: 20),

                  // Support
                  _buildSectionHeader('Support'),
                  _buildSettingsCard([
                    // _buildActionTile(
                    //   'Settings',
                    //   'App preferences and configuration',
                    //   Icons.settings,
                    //   () {
                    //     Navigator.push(
                    //       context,
                    //       MaterialPageRoute(builder: (_) => SettingsScreen()),
                    //     );
                    //   },
                    // ),
                    // _buildDivider(),
                    // _buildActionTile(
                    //   'Notifications',
                    //   'Manage your notifications',
                    //   Icons.notifications,
                    //   () {
                    //     Navigator.push(
                    //       context,
                    //       MaterialPageRoute(builder: (_) => NotificationsScreen()),
                    //     );
                    //   },
                    // ),
                    _buildDivider(),
                    _buildActionTile(
                      'Support',
                      'Get help and assistance',
                      Icons.support,
                      () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => HelpScreen()),
                        );
                      },
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Privacy Policy',
                      'Read our privacy policy',
                      Icons.privacy_tip,
                      () => _openWebPage('https://paamintl.org/privacy-policy', 'Privacy Policy'),
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Terms & Conditions',
                      'Read our terms and conditions',
                      Icons.description,
                      () => _openWebPage('https://paamintl.org/service-terms', 'Terms & Conditions'),
                    ),
                    _buildDivider(),
                    _buildActionTile(
                      'Delete Account',
                      'Request account deletion',
                      Icons.delete_forever,
                      _requestAccountDeletion,
                      iconColor: primaryColor,
                    ),
                  ]),

                  SizedBox(height: 20),

                  // Share Section
                  _buildSectionHeader('Share'),
                  _buildSettingsCard([
                    _buildActionTile(
                      'Share App',
                      'Tell others about PAAM',
                      Icons.share,
                      _shareApp,
                    ),
                  ]),

                  SizedBox(height: 30),

                  // Logout Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _logout,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        padding: EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.logout, color: Colors.white),
                          SizedBox(width: 8),
                          Text(
                            'Logout',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: 30),
                ],
              ),
            ),
          ],
        ),
      ),

      // ===== Bottom Navigation Bar =====
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.book), label: 'Training'),
          BottomNavigationBarItem(
            icon: Icon(Icons.library_books),
            label: 'Resources',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.monetization_on),
            label: 'Donation',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.more_horiz), label: 'More'),
        ],
        currentIndex: 3,
        onTap: (index) {
          if (index == 0) {
            Navigator.pushNamed(context, '/training');
          } else if (index == 1) {
            Navigator.pushNamed(context, '/resources');
          } else if (index == 2) {
            Navigator.pushNamed(context, '/donation');
          }
        },
      ),
    );
  }
}
