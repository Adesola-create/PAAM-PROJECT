import 'package:flutter/material.dart';
import 'constants.dart';

class BookReaderScreen extends StatefulWidget {
  final Map<String, dynamic> book;

  const BookReaderScreen({super.key, required this.book});

  @override
  State<BookReaderScreen> createState() => _BookReaderScreenState();
}

class _BookReaderScreenState extends State<BookReaderScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  double _fontSize = 16.0;
  bool _isDarkMode = false;
  
  // Sample book content - in real app, this would come from API/database
  List<String> _bookPages = [];

  @override
  void initState() {
    super.initState();
    _loadBookContent();
  }

  void _loadBookContent() {
    // Sample content - replace with actual book content from API
    final content = widget.book['content'] ?? _getSampleContent();
    _bookPages = _splitContentIntoPages(content);
  }

  String _getSampleContent() {
    return """Chapter 1: Introduction

This is the beginning of our spiritual journey. In this chapter, we will explore the fundamental principles that guide our faith and understanding.

The path of spiritual growth requires dedication, patience, and an open heart. As we embark on this journey together, remember that every step forward is a victory, no matter how small it may seem.

Chapter 2: Foundation of Faith

Faith is not merely belief without evidence; it is trust in the unseen based on what we have experienced of God's goodness and faithfulness. Throughout history, countless individuals have walked this path before us, leaving behind testimonies of God's grace and mercy.

When we face challenges, it is our faith that sustains us. It is the anchor that keeps us steady when the storms of life threaten to overwhelm us.

Chapter 3: Prayer and Meditation

Prayer is our direct line of communication with the Divine. It is through prayer that we express our gratitude, seek guidance, and find comfort in times of need.

Meditation, on the other hand, is the practice of quieting our minds and opening our hearts to receive God's wisdom and peace. Together, prayer and meditation form the cornerstone of our spiritual practice.

Chapter 4: Community and Fellowship

We are not meant to walk this journey alone. The community of believers provides support, encouragement, and accountability as we grow in our faith.

Fellowship with others who share our beliefs strengthens our resolve and reminds us that we are part of something greater than ourselves.

Chapter 5: Service and Love

True faith is demonstrated through our actions. When we serve others with love and compassion, we reflect the character of God in our daily lives.

Service is not just about grand gestures; it is found in the small acts of kindness we show to those around us every day.

Conclusion

As we conclude this journey together, remember that this is just the beginning. The principles we have explored here are meant to be lived out in your daily life.

May you continue to grow in wisdom, love, and faith as you walk this path with confidence and joy.""";
  }

  List<String> _splitContentIntoPages(String content) {
    final words = content.split(' ');
    final pages = <String>[];
    final wordsPerPage = 200; // Adjust based on screen size and font size
    
    for (int i = 0; i < words.length; i += wordsPerPage) {
      final endIndex = (i + wordsPerPage < words.length) ? i + wordsPerPage : words.length;
      pages.add(words.sublist(i, endIndex).join(' '));
    }
    
    return pages.isEmpty ? ['No content available'] : pages;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _isDarkMode ? Colors.black : Colors.white,
      appBar: AppBar(
        title: Text(
          widget.book['title'] ?? 'Book Reader',
          style: TextStyle(color: _isDarkMode ? Colors.white : Colors.black),
        ),
        backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.white,
        iconTheme: IconThemeData(color: _isDarkMode ? Colors.white : Colors.black),
        actions: [
          IconButton(
            icon: Icon(Icons.settings),
            onPressed: _showReaderSettings,
          ),
        ],
      ),
      body: Column(
        children: [
          // Progress indicator
          Container(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text(
                  'Page ${_currentPage + 1} of ${_bookPages.length}',
                  style: TextStyle(
                    color: _isDarkMode ? Colors.white70 : Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                Spacer(),
                Text(
                  '${((_currentPage + 1) / _bookPages.length * 100).toInt()}%',
                  style: TextStyle(
                    color: _isDarkMode ? Colors.white70 : Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          LinearProgressIndicator(
            value: (_currentPage + 1) / _bookPages.length,
            backgroundColor: _isDarkMode ? Colors.grey[800] : Colors.grey[300],
            valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
          ),
          
          // Book content
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemCount: _bookPages.length,
              itemBuilder: (context, index) {
                return Container(
                  padding: EdgeInsets.all(20),
                  child: SingleChildScrollView(
                    child: Text(
                      _bookPages[index],
                      style: TextStyle(
                        fontSize: _fontSize,
                        height: 1.6,
                        color: _isDarkMode ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Navigation controls
          Container(
            padding: EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton.icon(
                  onPressed: _currentPage > 0 ? _previousPage : null,
                  icon: Icon(Icons.arrow_back),
                  label: Text('Previous'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _currentPage < _bookPages.length - 1 ? _nextPage : null,
                  icon: Icon(Icons.arrow_forward),
                  label: Text('Next'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _nextPage() {
    if (_currentPage < _bookPages.length - 1) {
      _pageController.nextPage(
        duration: Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _showReaderSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _isDarkMode ? Colors.grey[900] : Colors.white,
      builder: (context) => Container(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Reader Settings',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _isDarkMode ? Colors.white : Colors.black,
              ),
            ),
            SizedBox(height: 20),
            
            // Font size control
            Row(
              children: [
                Text(
                  'Font Size',
                  style: TextStyle(
                    color: _isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                Spacer(),
                IconButton(
                  onPressed: () {
                    setState(() {
                      if (_fontSize > 12) _fontSize -= 2;
                    });
                  },
                  icon: Icon(Icons.remove, color: _isDarkMode ? Colors.white : Colors.black),
                ),
                Text(
                  '${_fontSize.toInt()}',
                  style: TextStyle(
                    color: _isDarkMode ? Colors.white : Colors.black,
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      if (_fontSize < 24) _fontSize += 2;
                    });
                  },
                  icon: Icon(Icons.add, color: _isDarkMode ? Colors.white : Colors.black),
                ),
              ],
            ),
            
            // Dark mode toggle
            SwitchListTile(
              title: Text(
                'Dark Mode',
                style: TextStyle(
                  color: _isDarkMode ? Colors.white : Colors.black,
                ),
              ),
              value: _isDarkMode,
              onChanged: (value) {
                setState(() {
                  _isDarkMode = value;
                });
              },
              activeThumbColor: primaryColor,
            ),
            
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                minimumSize: Size(double.infinity, 45),
              ),
              child: Text(
                'Done',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}