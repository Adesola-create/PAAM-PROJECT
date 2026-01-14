import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'constants.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  _HelpScreenState createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String searchQuery = '';
  
  final List<FAQItem> faqs = [
    FAQItem(
      'How do I reset my password?',
      'To reset your password, go to the login screen and tap "Forgot Password". Enter your email address and follow the instructions sent to your email.',
      'account',
    ),
    // FAQItem(
    //   'How do I join a community group?',
    //   'Navigate to the Community tab, browse available groups, and tap "Join" on any group that interests you. Some groups may require approval from group leaders.',
    //   'community',
    // ),
    // FAQItem(
    //   'Can I download training materials offline?',
    //   'Yes! In each training module, look for the download icon. Downloaded content will be available even without internet connection.',
    //   'training',
    // ),
    // FAQItem(
    //   'How do I make a donation?',
    //   'Go to the Giving tab, select your donation amount and frequency, then choose your payment method. All donations are secure and tax-deductible.',
    //   'giving',
    // ),
    // FAQItem(
    //   'How do I turn off notifications?',
    //   'Go to Settings > Notifications and toggle off the types of notifications you don\'t want to receive.',
    //   'settings',
    // ),
    FAQItem(
      'How do I change my profile information?',
      'Go to More > Profile, then tap the edit button to update your name, email, phone number, and profile picture.',
      'account',
    ),
    FAQItem(
      'What if I\'m having technical issues?',
      'Try restarting the app first. If issues persist, contact our support team through the "Contact Us" option in this help section.',
      'technical',
    ),
  ];

  final List<Tutorial> tutorials = [
    Tutorial(
      'Getting Started',
      'Learn the basics of using PAAM Digital Hub',
      Icons.play_circle_fill,
      '5 min',
      Colors.blue,
    ),
    Tutorial(
      'Training Modules',
      'How to access and complete training courses',
      Icons.school,
      '8 min',
      Colors.green,
    ),
    Tutorial(
      'Community Features',
      'Connecting with other members',
      Icons.people,
      '6 min',
      Colors.purple,
    ),
    Tutorial(
      'Prayer & Devotions',
      'Using daily verse and prayer features',
      Icons.self_improvement,
      '4 min',
      Colors.orange,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: 1);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('Help & Support'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'FAQ'),
            Tab(text: 'Contact'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildFAQTab(),
          _buildContactTab(),
        ],
      ),
    );
  }

  Widget _buildFAQTab() {
    final filteredFAQs = faqs.where((faq) {
      return faq.question.toLowerCase().contains(searchQuery.toLowerCase()) ||
             faq.answer.toLowerCase().contains(searchQuery.toLowerCase());
    }).toList();

    return Column(
      children: [
        
        SizedBox(height: 20),
        
        // FAQ List
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.symmetric(horizontal: 20),
            itemCount: filteredFAQs.length,
            itemBuilder: (context, index) {
              return _buildFAQCard(filteredFAQs[index]);
            },
          ),
        ),
      ],
    );
  }


  Widget _buildContactTab() {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Get in Touch',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'We\'re here to help! Choose the best way to reach us.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 30),
            
            // Contact Options
            _buildContactCard(
              'Send us a Message',
              'Get personalized help from our support team',
              Icons.message,
              Colors.blue,
              () => _sendSMS(),
            ),
            
            _buildContactCard(
              'Call Support',
              'Speak directly with a support representative',
              Icons.phone,
              Colors.green,
              () => _callSupport(),
            ),
            
            _buildContactCard(
              'Email Us',
              'Send us an email and we\'ll respond within 24 hours',
              Icons.email,
              Colors.orange,
              () => _emailSupport(),
            ),
            
            // _buildContactCard(
            //   'Live Chat',
            //   'Chat with us in real-time (Mon-Fri, 9AM-5PM)',
            //   Icons.chat,
            //   Colors.purple,
            //   () => _startLiveChat(),
            // ),
            
            SizedBox(height: 30),
            
            // Office Hours
            Container(
              padding: EdgeInsets.all(20),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.schedule, color: primaryColor),
                      SizedBox(width: 10),
                      Text(
                        'Support Hours',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 15),
                  _buildHoursRow('Monday - Friday', '9:00 AM - 5:00 PM WAT'),
                  _buildHoursRow('Saturday', '10:00 AM - 2:00 PM WAT'),
                  _buildHoursRow('Sunday', 'Closed'),
                  SizedBox(height: 15),
                  Text(
                    'Emergency support is available 24/7 for critical issues.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildFAQCard(FAQItem faq) {
    return Container(
      margin: EdgeInsets.only(bottom: 15),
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
      child: ExpansionTile(
        title: Text(
          faq.question,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        children: [
          Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              faq.answer,
              style: TextStyle(
                color: Colors.grey[700],
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }



  Widget _buildContactCard(
    String title,
    String description,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Container(
      margin: EdgeInsets.only(bottom: 15),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        elevation: 2,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(15),
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      SizedBox(height: 5),
                      Text(
                        description,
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
      ),
    );
  }

  Widget _buildHoursRow(String day, String hours) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            day,
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          Text(
            hours,
            style: TextStyle(
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  void _sendSMS() async {
    final Uri smsUri = Uri(
      scheme: 'sms',
      path: '+2347038894202',
      // queryParameters: {'body': 'Hi PAAM Support, '},
    );
    if (await canLaunchUrl(smsUri)) {
      await launchUrl(smsUri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not launch SMS app')),
      );
    }
  }

  void _callSupport() async {
    final Uri phoneUri = Uri(scheme: 'tel', path: '+2347038894202');
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not launch phone dialer')),
      );
    }
  }

  void _emailSupport() async {
    final Uri emailUri = Uri(
      scheme: 'mailto',
      path: 'info@paamintl.org',
      query: 'subject=PAAM App Support Request',
    );
    if (await canLaunchUrl(emailUri)) {
      await launchUrl(emailUri);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not launch email client')),
      );
    }
  }

}

class FAQItem {
  final String question;
  final String answer;
  final String category;

  FAQItem(this.question, this.answer, this.category);
}

class Tutorial {
  final String title;
  final String description;
  final IconData icon;
  final String duration;
  final Color color;

  Tutorial(this.title, this.description, this.icon, this.duration, this.color);
}
