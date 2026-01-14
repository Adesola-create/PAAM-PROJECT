// lesson_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'constants.dart';
import 'Training.dart';

class LessonScreen extends StatefulWidget {
  final int lessonIndex;
  final int currentModuleIndex;
  final int totalModules;
  final dynamic lessonData;
  final dynamic moduleData;

  const LessonScreen({
    super.key,
    required this.lessonIndex,
    required this.currentModuleIndex,
    required this.totalModules,
    this.lessonData,
    this.moduleData,
  });

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  bool isPlaying = false;
  bool isPaused = false;
  late FlutterTts _flutterTts;
  String? currentText;
  bool isAlreadyCompleted = false;
  List<String> _textChunks = [];
  int _currentChunkIndex = 0;

  @override
  void initState() {
    super.initState();
    _initTts();
    _checkCompletionStatus();
  }

  void _initTts() async {
    _flutterTts = FlutterTts();

    try {
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.6);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      await _flutterTts.awaitSpeakCompletion(false);

      _flutterTts.setStartHandler(() {
        //print('TTS Started');
        if (mounted) {
          setState(() {
            isPlaying = true;
            isPaused = false;
          });
        }
      });

      _flutterTts.setCompletionHandler(() {
       // print('TTS Completed');
        if (mounted) {
          if (_currentChunkIndex < _textChunks.length && isPlaying) {
            // Continue with next chunk
            _speakNextChunk();
          } else {
            // All chunks completed
            setState(() {
              isPlaying = false;
              isPaused = false;
            });
          }
        }
      });

      // Set speech rate and other properties
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setPauseHandler(() {
       // print('TTS Paused');
        if (mounted) {
          setState(() {
            isPlaying = false;
            isPaused = true;
          });
        }
      });

      _flutterTts.setContinueHandler(() {
        //print('TTS Resumed');
        if (mounted) {
          setState(() {
            isPlaying = true;
            isPaused = false;
          });
        }
      });

      _flutterTts.setErrorHandler((msg) {
        //print('TTS Error: $msg');
        if (mounted) {
          setState(() {
            isPlaying = false;
            isPaused = false;
          });
        }
      });

      //print('TTS Initialized successfully');
    } catch (e) {
      //print('TTS Initialization error: $e');
    }
  }

  String _stripHtmlTags(String htmlString) {
    RegExp exp = RegExp(r"<[^>]*>", multiLine: true, caseSensitive: true);
    return htmlString.replaceAll(exp, '').replaceAll('&nbsp;', ' ').trim();
  }

  Future<void> _speakLongText(String text) async {
    await _flutterTts.stop();
    
    String cleanText = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    
    // Split into smaller chunks (2000 chars max)
    _textChunks = [];
    int start = 0;
    const int chunkSize = 2000;
    
    while (start < cleanText.length) {
      int end = (start + chunkSize).clamp(0, cleanText.length);
      
      if (end < cleanText.length) {
        int lastSpace = cleanText.lastIndexOf(' ', end);
        if (lastSpace > start) end = lastSpace;
      }
      
      _textChunks.add(cleanText.substring(start, end).trim());
      start = end + 1;
    }
    
    _currentChunkIndex = 0;
    _speakNextChunk();
  }
  
  void _speakNextChunk() async {
    if (_currentChunkIndex < _textChunks.length && isPlaying) {
      await _flutterTts.speak(_textChunks[_currentChunkIndex]);
      _currentChunkIndex++;
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _checkCompletionStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lessonId = widget.lessonData?['id']?.toString() ?? '';
      final moduleId = widget.moduleData?['id']?.toString() ?? '';
      final completionKey = 'lesson_completed_${lessonId}_$moduleId';
      
      // Check if module is completed from API
      final lessonStatus = widget.lessonData?['lock']?.toString();
      if (lessonStatus == 'completed') {
        setState(() {
          isAlreadyCompleted = true;
        });
      } else {
        setState(() {
          isAlreadyCompleted = prefs.getBool(completionKey) ?? false;
        });
      }
    } catch (e) {
      //print('Error checking completion status: $e');
    }
  }

  Future<void> _logLessonProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final allKeys = prefs.getKeys();
      //print('All SharedPreferences keys: $allKeys');

      final apiKey = prefs.getString('apikey');
      final userData = prefs.getString('userData') ?? '';
      if (apiKey == null || userData.isEmpty) {
        //print('Missing user credentials for progress logging');
        return;
      }

      final userDataArr = jsonDecode(userData);
      final userId = userDataArr['id'];

      // Prefer numeric IDs where possible
      // final courseIdStr = widget.lessonData?['id']?.toString() ?? '';
      // final moduleIdStr = widget.moduleData?['id']?.toString() ?? '';
      // final courseIdInt = int.tryParse(courseIdStr);
      // final moduleIdInt = int.tryParse(moduleIdStr);

      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'coursecompletion',
          'course_id': widget.lessonData?['id']?.toString() ?? '',
          'user_id': userId.toString(),
        },
      );
      final headers = {
        'Authorization': apiKey,
      };

      //print('Logging lesson progress — URL: $uri');
      //print('Headers: $headers');

      final response = await http
          .get(uri, headers: headers)
          .timeout(Duration(seconds: 10));

      // Log lesson completion locally for offline sync
      final lessonId = widget.lessonData?['id']?.toString() ?? '';
      final moduleId = widget.moduleData?['id']?.toString() ?? '';
      await TrainingPage.logLessonCompletion(moduleId, lessonId);
      
      // debugPrint('[LessonScreen] Mark as Read API status: ${response.statusCode}');
      // debugPrint('[LessonScreen] Mark as Read API body: ${response.body}');
    
      if (response.statusCode == 200) {
       // final data = jsonDecode(response.body);
 
        final prefs = await SharedPreferences.getInstance();
        final completionKey = 'lesson_completed_${lessonId}_$moduleId';
        await prefs.setBool(completionKey, true);
        //navigate to training screen
          Navigator.pop(context, true);

      } else {
       // print('Failed to log progress - Status: ${response.statusCode}');
        // Try fallback to older table/field names in case backend expects them

      }
    } catch (e) {
      //print('Error logging lesson progress: $e');
    }
  }

  Widget _buildContent() {
    final content =
        widget.lessonData?['content'] ??
        widget.lessonData?['description'] ??
        "Complete this lesson to advance your training. Review the material carefully before taking the quiz.";

    Widget contentWidget;
    // Check if content contains HTML tags
    if (content.contains('<') && content.contains('>')) {
      contentWidget = Html(
        data: content,
        style: {
          "body": Style(
            fontSize: FontSize(15),
            lineHeight: LineHeight(1.6),
            color: Colors.grey[800],
            fontFamily: 'Poppins',
            textAlign: TextAlign.justify,
            margin: Margins.zero,
            padding: HtmlPaddings.zero,
          ),
          "p": Style(margin: Margins.only(bottom: 12)),
          "h1, h2, h3, h4, h5, h6": Style(
            fontWeight: FontWeight.bold,
            margin: Margins.only(top: 16, bottom: 8),
          ),
        },
      );
    } else {
      // Fallback to plain text
      contentWidget = Text(
        content,
        textAlign: TextAlign.justify,
        style: GoogleFonts.poppins(
          fontSize: 15,
          height: 1.6,
          color: Colors.grey[800],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        contentWidget,
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: isAlreadyCompleted
                ? null
                : () async {
                    await _logLessonProgress();
                    setState(() {
                      isAlreadyCompleted = true;
                    });
                    Navigator.pop(context, true);
                  },
            style: isAlreadyCompleted
                ? ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  )
                : OutlinedButton.styleFrom(
                    side: BorderSide(color: primaryColor),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isAlreadyCompleted)
                  Icon(Icons.check_circle, size: 20, color: Colors.grey),
                if (isAlreadyCompleted) SizedBox(width: 8),
                Text(
                  isAlreadyCompleted ? "Completed" : "Mark as Read",
                  style: GoogleFonts.poppins(
                    color: isAlreadyCompleted ? Colors.grey : primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Lesson ${widget.lessonIndex + 1}",
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context, false),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: ElevatedButton.icon(
              onPressed: () async {
                if (isPlaying) {
                  await _flutterTts.stop();
                  setState(() {
                    isPlaying = false;
                    isPaused = false;
                  });
                } else {
                  final content =
                      widget.lessonData?['content'] ??
                      widget.lessonData?['description'] ??
                      "Complete this lesson to advance your training. Review the material carefully before taking the quiz.";
                  final textToSpeak = _stripHtmlTags(content);

                  if (textToSpeak.isNotEmpty) {
                    currentText = textToSpeak;
                    setState(() {
                      isPlaying = true;
                    });
                    // Start speaking immediately without await to prevent UI blocking
                    _speakLongText(currentText!);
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
              icon: Icon(isPlaying ? Icons.stop : Icons.play_arrow, size: 18),
              label: Text(
                isPlaying ? "Stop" : "Listen",
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${widget.lessonData?['title'] ?? 'Training Lesson'}",
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "${widget.lessonData?['description'] ?? 'Training description'}",
              style: GoogleFonts.poppins(fontSize: 16),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                child: _buildContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
