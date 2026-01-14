import 'package:flutter/material.dart';
import 'constants.dart';

class FocusOfTheDayScreen extends StatefulWidget {
  final List<Map<String, dynamic>> prayerFocusData;
  final int currentIndex;

  const FocusOfTheDayScreen({
    super.key,
    required this.prayerFocusData,
    required this.currentIndex,
  });

  @override
  _FocusOfTheDayScreenState createState() => _FocusOfTheDayScreenState();
}

class _FocusOfTheDayScreenState extends State<FocusOfTheDayScreen> {
  int currentIndex = 0;
  bool isCompleted = false;
  List<Map<String, dynamic>> focuses = [];
  final bool _isLoading = false;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 1000); // Start from middle for infinite scroll
    currentIndex = 0; // Today's date
    // Build local focuses list but keep original id for day-of-year matching
    focuses = widget.prayerFocusData
        .map(
          (focus) => {
            'id': focus['id']?.toString() ?? '',
            'title': focus['title']?.toString() ?? '',
            'subtitle': focus['subtitle']?.toString() ?? '',
            'description': focus['description']?.toString() ?? '',
            'date':
                focus['date']?.toString() ?? DateTime.now().toIso8601String(),
            'icon': Icons.favorite,
            'color': Colors.pink,
            'actionSteps':
                focus['actionSteps'] is List &&
                    (focus['actionSteps'] as List).isNotEmpty
                ? List<String>.from(
                    focus['actionSteps'].map((s) => s.toString()),
                  )
                : ['Pray and reflect', 'Meditate on God\'s word'],
          },
        )
        .toList();

    // Select today's focus by matching id to day-of-year when possible
    try {
      final now = DateTime.now();
      final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
      final foundIndex = focuses.indexWhere((f) {
        final idStr = (f['id'] ?? '').toString();
        final idInt = int.tryParse(idStr);
        return idInt != null && idInt == dayOfYear;
      });

      if (foundIndex >= 0) {
        currentIndex = foundIndex;
      } else {
        // fallback to provided index, clamped to available items
        currentIndex = (widget.currentIndex < focuses.length)
            ? widget.currentIndex
            : 0;
      }
    } catch (e) {
      currentIndex = (widget.currentIndex < focuses.length)
          ? widget.currentIndex
          : 0;
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: Text('Focus of the Day'),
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
        title: Text('Focus of the Day'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          // Header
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
                Builder(
                  builder: (context) {
                    final today = DateTime.now();
                    final displayDate = today.add(Duration(days: currentIndex));
                    return Text(
                      _formatDate(displayDate),
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    );
                  },
                ),
                SizedBox(height: 8),
                Text(
                  'Prayer Focus',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 15),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    focuses.isNotEmpty
                        ? '${currentIndex + 1} of ${focuses.length}'
                        : '0 of 0',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: focuses.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.favorite_outline,
                          size: 64,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No prayer focus available',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Check back later for daily guidance',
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
                        isCompleted = false;
                      });
                    },
                    itemBuilder: (context, index) {
                      final adjustedIndex = index - 1000;
                      final focusIndex = adjustedIndex.abs() % focuses.length;
                      return _buildFocusCard(focuses[focusIndex]);
                    },
                  ),
          ),

          // Date indicator
          if (focuses.isNotEmpty)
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

  Widget _buildFocusCard(Map<String, dynamic> focus) {
    return SingleChildScrollView(
      child: Container(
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Focus icon and title
              Row(
                children: [
                 
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          focus['title'],
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 5),
                        Text(
                          focus['subtitle'],
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: 25),

              // Description
              Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: (focus['color'] as Color).withOpacity(0.05),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: (focus['color'] as Color).withOpacity(0.1),
                  ),
                ),
                child: Text(
                  focus['description'],
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                    height: 1.5,
                  ),
                ),
              ),

              SizedBox(height: 25),

              // Action steps
              Text(
                'Today\'s Action Steps',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),

              SizedBox(height: 15),

              ...(focus['actionSteps'] as List<String>).asMap().entries.map((
                entry,
              ) {
                int index = entry.key;
                String step = entry.value;
                return Container(
                  margin: EdgeInsets.only(bottom: 12),
                  padding: EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: (focus['color'] as Color).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: focus['color'] as Color,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 15),
                      Expanded(
                        child: Text(
                          step,
                          style: TextStyle(fontSize: 14, color: Colors.black87),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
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

class PrayerFocus {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color color;
  final DateTime date;
  final List<String> actionSteps;

  PrayerFocus(
    this.title,
    this.subtitle,
    this.description,
    this.icon,
    this.color,
    this.date,
    this.actionSteps,
  );

  factory PrayerFocus.fromMap(Map<String, dynamic> map) {
    return PrayerFocus(
      map['title'] ?? '',
      'Focus on prayer and reflection',
      map['content'] ?? '',
      Icons.favorite,
      Colors.pink,
      DateTime.parse(map['date']),
      ['Pray and reflect', 'Meditate on God\'s word'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': description,
      'date': date.toIso8601String(),
    };
  }
}
