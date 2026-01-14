import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'constants.dart';
import 'services/devotional_service.dart';
import 'package:http/http.dart' as http;

class DevotionalScreen extends StatefulWidget {
  const DevotionalScreen({super.key});

  @override
  State<DevotionalScreen> createState() => _DevotionalScreenState();
}

class _DevotionalScreenState extends State<DevotionalScreen> {
  bool isPlaying = false;
  List<Devotional> devotionals = [];
  Devotional? currentDevotional;
  bool _isLoading = true;
  String _errorMessage = '';
  late FlutterTts _flutterTts;

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _initTts();
    _fetchDevotionals();
  }

  void _initTts() {
    _flutterTts = FlutterTts();
    _flutterTts.setCompletionHandler(() {
      setState(() {
        isPlaying = false;
      });
    });
  }

  String _stripHtmlTags(String htmlString) {
    RegExp exp = RegExp(r"<[^>]*>", multiLine: true, caseSensitive: true);
    return htmlString.replaceAll(exp, '').replaceAll('&nbsp;', ' ').trim();
  }

  Future<void> _speakLongText(String text) async {
    const int maxLength = 4000;
    if (text.length <= maxLength) {
      await _flutterTts.speak(text);
      return;
    }

    List<String> chunks = [];
    int start = 0;
    while (start < text.length) {
      int end = start + maxLength;
      if (end >= text.length) {
        chunks.add(text.substring(start));
        break;
      }

      int lastSpace = text.lastIndexOf(' ', end);
      if (lastSpace > start) {
        end = lastSpace;
      }

      chunks.add(text.substring(start, end));
      start = end + 1;
    }

    for (String chunk in chunks) {
      if (!isPlaying) break;
      await _flutterTts.speak(chunk);
      await _flutterTts.awaitSpeakCompletion(true);
    }
  }

  // Fetch raw devotional list from API. Returns the raw JSON list (not mapped).
  Future<List<dynamic>> _fetchDevotionalsFromApi() async {
        //print("fetching devotionals");
    final prefs = await SharedPreferences.getInstance();
    final apiKey = prefs.getString('apikey') ?? '';
    final url = Uri.parse('https://v1.paamintl.org/user?endpoint=selectentry&table=devotionals');

    final response = await http
        .get(
          url,
          headers: {
            'Authorization': apiKey,
          },
        )
        .timeout(const Duration(seconds: 15));


    if (response.statusCode != 200) {
      throw Exception('Failed to load devotionals (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map &&
        decoded.containsKey('status') &&
        decoded['status'] == 'success') {
      return decoded['data'] ?? [];
    } else if (decoded is List) {
      return decoded;
    } else if (decoded is Map && decoded.containsKey('data')) {
      return decoded['data'] ?? [];
    }

    return [];
  }

  Future<void> _fetchDevotionals() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });
  
      // Try to load from SharedPreferences first
      final prefs = await SharedPreferences.getInstance();
      final cachedDevotionals = prefs.getString('devotionals');
      final lastFetchDate = prefs.getString('devotionals_fetch_date');
      final today = DateTime.now().toIso8601String().split('T')[0];

      if (cachedDevotionals != null && lastFetchDate == today) {
        // Use cached data
        final List<dynamic> data = jsonDecode(cachedDevotionals);
        devotionals = data.map((json) => Devotional.fromJson(json)).toList();
        _setTodaysDevotional();
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      // Fetch from API and save raw JSON to prefs for offline use
      final List<dynamic> data = await _fetchDevotionalsFromApi();
      if (data.isNotEmpty) {
        devotionals = data.map((json) => Devotional.fromJson(json)).toList();
        await prefs.setString('devotionals', jsonEncode(data));
        await prefs.setString('devotionals_fetch_date', today);
        _setTodaysDevotional();
        if (mounted) setState(() => _isLoading = false);
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = 'No devotionals found';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Network error. Please check your connection and try again.';
          _isLoading = false;
        });
      }
    }
  }

  void _setTodaysDevotional() async {
    if (devotionals.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().split('T')[0];
    final lastDevotionalDate = prefs.getString('last_devotional_date');
    final currentDevotionalIndex =
        prefs.getInt('current_devotional_index') ?? 0;

    if (lastDevotionalDate == today &&
        currentDevotionalIndex < devotionals.length) {
      // Same day, show same devotional
      currentDevotional = devotionals[currentDevotionalIndex];
    } else {
      // New day or first time, find next unread devotional
      final viewedDevotionals = prefs.getStringList('viewed_devotionals') ?? [];
      int nextIndex = currentDevotionalIndex;

      for (int i = 0; i < devotionals.length; i++) {
        final isViewed = viewedDevotionals.any((v) => v.startsWith('$i'));
        if (!isViewed) {
          nextIndex = i;
          break;
        }
      }

      currentDevotional = devotionals[nextIndex];
      await prefs.setString('last_devotional_date', today);
      await prefs.setInt('current_devotional_index', nextIndex);
    }

    // Automatically mark as read when page opens
    await _markCurrentAsRead();
  }

  Future<void> _markAsViewed(int index) async {
    final prefs = await SharedPreferences.getInstance();
    final viewedDevotionals = prefs.getStringList('viewed_devotionals') ?? [];
    final devotionalKey =
        '${index}_${DateTime.now().toIso8601String().split('T')[0]}';

    if (!viewedDevotionals.contains(devotionalKey)) {
      viewedDevotionals.add(devotionalKey);
      await prefs.setStringList('viewed_devotionals', viewedDevotionals);
    }
  }

  Future<void> _markCurrentAsRead() async {
    if (currentDevotional == null) return;

    final prefs = await SharedPreferences.getInstance();
    final currentIndex = prefs.getInt('current_devotional_index') ?? 0;
    await _markAsViewed(currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Daily Devotional",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),

        actions: [
          IconButton(
            icon: Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      DevotionalHistoryScreen(devotionals: devotionals),
                ),
              );
            },
          ),
          if (currentDevotional?.content != null)
            Container(
              margin: const EdgeInsets.only(right: 16),
              child: ElevatedButton.icon(
                onPressed: () async {
                  if (isPlaying) {
                    await _flutterTts.stop();
                    setState(() {
                      isPlaying = false;
                    });
                  } else {
                    if (currentDevotional?.content != null) {
                      String textToRead = _stripHtmlTags(
                        currentDevotional!.content,
                      );
                      await _speakLongText(textToRead);
                      setState(() {
                        isPlaying = true;
                      });
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                icon: Icon(
                  isPlaying ? Icons.pause : Icons.play_arrow,
                  size: 18,
                ),
                label: Text(
                  isPlaying ? "Pause" : "Listen",
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
          // IconButton(
          //   onPressed: _fetchDevotionals,
          //   icon: Icon(Icons.refresh),
          // ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : currentDevotional == null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.book_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'No Devotionals Available',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _errorMessage.isNotEmpty
                        ? _errorMessage
                        : 'Please try again later',
                    style: TextStyle(color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _fetchDevotionals,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                    ),
                    child: Text('Retry', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_errorMessage.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.orange.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.orange,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage,
                              style: TextStyle(
                                color: Colors.orange[800],
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                  Text(
                    currentDevotional?.title ?? "Daily Devotional",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Memory Verse",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          currentDevotional?.audioUrl ?? "Memory Verse",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[700],
                            height: 1.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),

                  Html(
                    data:
                        currentDevotional?.content ??
                        "<p>Loading devotional content...</p>",
                    style: {
                      "body": Style(
                        fontSize: FontSize(16),
                        color: Colors.grey[700],
                        lineHeight: LineHeight(1.5),
                        margin: Margins.zero,
                        padding: HtmlPaddings.zero,
                        textAlign: TextAlign.justify,
                      ),
                    },
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Prayer Challenge",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Try dedicating 15 minutes each morning to prayer for the next week. Notice how it impacts your day and your relationship with God.",
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[700],
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  int _getCurrentDay() {
    final startDate = DateTime(2024, 1, 1);
    final today = DateTime.now();
    return today.difference(startDate).inDays + 1;
  }
}

class DevotionalHistoryScreen extends StatefulWidget {
  final List<Devotional> devotionals;

  const DevotionalHistoryScreen({super.key, required this.devotionals});

  @override
  State<DevotionalHistoryScreen> createState() =>
      _DevotionalHistoryScreenState();
}

class _DevotionalHistoryScreenState extends State<DevotionalHistoryScreen> {
  List<String> viewedDevotionals = [];

  @override
  void initState() {
    super.initState();
    _loadViewedDevotionals();
  }

  Future<void> _loadViewedDevotionals() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      viewedDevotionals = prefs.getStringList('viewed_devotionals') ?? [];
    });
  }

  @override
  Widget build(BuildContext context) {
    // Filter to show only read devotionals
    final readDevotionals = <int>[];
    for (int i = 0; i < widget.devotionals.length; i++) {
      final isViewed = viewedDevotionals.any((v) => v.startsWith('$i'));
      if (isViewed) {
        readDevotionals.add(i);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Devotional History'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: readDevotionals.isEmpty
          ? Center(child: Text('No devotionals read yet'))
          : ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: readDevotionals.length,
              itemBuilder: (context, listIndex) {
                final index = readDevotionals[listIndex];
                final devotional = widget.devotionals[index];

                return Card(
                  margin: EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: primaryColor.withOpacity(0.3),
                      width: 1,
                    ),
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.green,
                      child: Text(
                        '${index + 1}',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    title: Text(devotional.title ?? 'Day ${index + 1}'),
                    subtitle: Text('Read'),
                    trailing: Icon(Icons.arrow_forward_ios),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => DevotionalDetailScreen(
                            devotional: devotional,
                            dayNumber: index + 1,
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
    );
  }
}

class DevotionalDetailScreen extends StatefulWidget {
  final Devotional devotional;
  final int dayNumber;

  const DevotionalDetailScreen({
    super.key,
    required this.devotional,
    required this.dayNumber,
  });

  @override
  State<DevotionalDetailScreen> createState() => _DevotionalDetailScreenState();
}

class _DevotionalDetailScreenState extends State<DevotionalDetailScreen> {
  bool isPlaying = false;
  late FlutterTts _flutterTts;

  @override
  void initState() {
    super.initState();
    _initTts();
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  void _initTts() {
    _flutterTts = FlutterTts();
    _flutterTts.setCompletionHandler(() {
      setState(() {
        isPlaying = false;
      });
    });
  }

  String _stripHtmlTags(String htmlString) {
    RegExp exp = RegExp(r"<[^>]*>", multiLine: true, caseSensitive: true);
    return htmlString.replaceAll(exp, '').replaceAll('&nbsp;', ' ').trim();
  }

  Future<void> _speakLongText(String text) async {
    const int maxLength = 4000;
    if (text.length <= maxLength) {
      await _flutterTts.speak(text);
      return;
    }

    List<String> chunks = [];
    int start = 0;
    while (start < text.length) {
      int end = start + maxLength;
      if (end >= text.length) {
        chunks.add(text.substring(start));
        break;
      }

      int lastSpace = text.lastIndexOf(' ', end);
      if (lastSpace > start) {
        end = lastSpace;
      }

      chunks.add(text.substring(start, end));
      start = end + 1;
    }

    for (String chunk in chunks) {
      if (!isPlaying) break;
      await _flutterTts.speak(chunk);
      await _flutterTts.awaitSpeakCompletion(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Day ${widget.dayNumber} Devotional'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              onPressed: () async {
                if (isPlaying) {
                  await _flutterTts.stop();
                  setState(() {
                    isPlaying = false;
                  });
                } else {
                  String textToRead = _stripHtmlTags(
                    widget.devotional.content!,
                  );
                  await _speakLongText(textToRead);
                  setState(() {
                    isPlaying = true;
                  });
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow, size: 18),
              label: Text(
                isPlaying ? "Pause" : "Listen",
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.devotional.title ?? 'Daily Devotional',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Memory Verse",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.devotional.audioUrl ?? "Memory Verse",
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[700],
                      height: 1.5,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16),
            Html(
              data: widget.devotional.content ?? '<p>No content available</p>',
              style: {
                "body": Style(
                  fontSize: FontSize(16),
                  color: Colors.grey[700],
                  lineHeight: LineHeight(1.5),
                  textAlign: TextAlign.justify,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}
