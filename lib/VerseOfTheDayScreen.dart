import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'constants.dart';
import 'services/api_service.dart';

class CustomPageViewScrollPhysics extends ScrollPhysics {
  final int currentIndex;
  final int maxIndex;

  const CustomPageViewScrollPhysics({
    this.currentIndex = 0,
    this.maxIndex = 0,
    super.parent,
  });

  @override
  CustomPageViewScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return CustomPageViewScrollPhysics(
      currentIndex: currentIndex,
      maxIndex: maxIndex,
      parent: buildParent(ancestor),
    );
  }

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    if (currentIndex == 0 && value < position.pixels) {
      return value - position.pixels;
    }
    return super.applyBoundaryConditions(position, value);
  }
}

class VerseOfTheDayScreen extends StatefulWidget {
  const VerseOfTheDayScreen({super.key});

  @override
  _VerseOfTheDayScreenState createState() => _VerseOfTheDayScreenState();
}

class _VerseOfTheDayScreenState extends State<VerseOfTheDayScreen> {
  int currentIndex = 0;
  bool isFavorited = false;
  List<Map<String, dynamic>> verses = [];
  bool _isLoading = true;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 1000); // Start from middle for infinite scroll
    currentIndex = 0; // Today's date
    _fetchVerses();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _fetchVerses() async {
    try {
      final response = await ApiService.fetchVerseOfTheDay();
      if (response['status'] == 'success' && response['data'] != null) {
        final List<dynamic> versesData = response['data'];
        setState(() {
          verses = versesData
              .map(
                (verse) => {
                  'text': verse['content']?.toString() ?? '',
                  'reference': verse['bible_verse']?.toString() ?? '',
                  'reflection': verse['exhortation']?.toString() ?? '',
                  'date':
                      verse['created_at'] ?? DateTime.now().toIso8601String(),
                },
              )
              .toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: Text('Verse of the Day'),
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: Center(child: CircularProgressIndicator(color: primaryColor)),
      );
    }
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('Verse of the Day'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Header with date
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: primaryColor,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                // Dynamic date based on swipe position
                Builder(
                  builder: (context) {
                    final today = DateTime.now();
                    final displayDate = today.add(Duration(days: currentIndex));
                    return Text(
                      _formatDate(displayDate.toIso8601String()),
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    );
                  },
                ),
                SizedBox(height: 8),
                Text(
                  'Daily Inspiration',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: verses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.book_outlined,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No verses available',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Check back later for daily inspiration',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  )
                : PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) {
                      setState(() {
                        currentIndex = index - 1000; // Adjust for infinite scroll offset
                        isFavorited = false;
                      });
                    },
                    itemBuilder: (context, index) {
                      final adjustedIndex = index - 1000;
                      final verseIndex = adjustedIndex.abs() % verses.length;
                      return _buildVerseCard(verses[verseIndex]);
                    },
                  ),
          ),

          // Date indicator
          if (verses.isNotEmpty)
            Container(
              padding: EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    currentIndex == 0 
                        ? 'Today'
                        : currentIndex > 0 
                            ? '+${currentIndex} day${currentIndex > 1 ? 's' : ''}'
                            : '${currentIndex} day${currentIndex < -1 ? 's' : ''}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVerseCard(Map<String, dynamic> verse) {
    return Container(
      margin: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(30),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Quote icon
              Container(
                padding: EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.format_quote, size: 40, color: primaryColor),
              ),

              SizedBox(height: 30),

              // Verse text
              Text(
                '"${verse['text']}"',
                style: TextStyle(
                  fontSize: 20,
                  fontStyle: FontStyle.italic,
                  color: Colors.black87,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),

              SizedBox(height: 20),

              // Reference
              Container(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Text(
                  verse['reference'],
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ),

              SizedBox(height: 30),

              // Reflection
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          size: 20,
                          color: Colors.orange,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Reflection',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),
                    Text(
                      verse['reflection'],
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 30),

              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildActionButton(
                    icon: isFavorited ? Icons.favorite : Icons.favorite_border,
                    label: 'Favorite',
                    color: Colors.red,
                    onTap: () {
                      setState(() {
                        isFavorited = !isFavorited;
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isFavorited
                                ? 'Added to favorites'
                                : 'Removed from favorites',
                          ),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.copy,
                    label: 'Copy',
                    color: Colors.blue,
                    onTap: () {
                      Clipboard.setData(
                        ClipboardData(
                          text: '"${verse['text']}" - ${verse['reference']}',
                        ),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Verse copied to clipboard'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                  ),
                  _buildActionButton(
                    icon: Icons.share,
                    label: 'Share',
                    color: Colors.green,
                    onTap: () {
                      _shareVerse(verse);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }

  void _shareVerse(Map<String, dynamic> verse) {
    final verseText = '"${verse['text']}" - ${verse['reference']}';
    Share.share(
      '$verseText\n\nShared from PAAM Digital Hub',
      subject: 'Verse of the Day',
    );
  }

  String _formatDate(String dateString) {
    final date = DateTime.parse(dateString);
    final months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

class DailyVerse {
  final String text;
  final String reference;
  final DateTime date;
  final String reflection;

  DailyVerse(this.text, this.reference, this.date, this.reflection);

  factory DailyVerse.fromMap(Map<String, dynamic> map) {
    return DailyVerse(
      map['verse'] ?? '',
      map['reference'] ?? '',
      DateTime.parse(map['date']),
      map['exhortation'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'verse': text,
      'reference': reference,
      'date': date.toIso8601String(),
      'exhortation': reflection,
    };
  }
}
