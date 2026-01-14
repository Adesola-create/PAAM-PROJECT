// lesson_list.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'lesson_screen.dart';
import 'constants.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'quiz.dart';

class LessonList extends StatefulWidget {
  final int currentModuleIndex;
  final int totalModules;
  final dynamic moduleData;
  final List<dynamic> moduleContent;
  final String trainingTitle;

  const LessonList({
    super.key,
    required this.currentModuleIndex,
    required this.totalModules,
    this.moduleData,
    this.moduleContent = const [],
    required this.trainingTitle,
  });

  @override
  _LessonListState createState() => _LessonListState();
}

class _LessonListState extends State<LessonList> {
  List<dynamic> get lessons => moduleContent2.isNotEmpty ? moduleContent2 : [];

  // Effective module: prefer explicit widget.moduleData, otherwise take first element
  dynamic get module =>
      widget.moduleData ??
      (widget.moduleContent.isNotEmpty ? widget.moduleContent[0] : null);

  // track how many lessons passed (unlocked)
  int completedLessons = 0;
  bool isLoadingModules = true;
  List<dynamic> moduleContent2 = [];
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  Map<int, String> lessonCompletionDates = {};
  bool hasPassedQuiz = false;

  @override
  void initState() {
    super.initState();
    //debugPrint('[LessonList] ini....... lock status: ${module?['lock']}');
    _initializeVideo();
    _loadLessonDates();

    // If parent provided module lessons (preloaded), decide whether it's
    // actual lesson data or merely the module object passed as a single
    // element array. If it's lesson data, use it and skip fetching. If it's
    // the module object, fetch lessons using its id.
    if (widget.moduleContent.isNotEmpty) {
      final first = widget.moduleContent[0];
      final looksLikeModule =
          first is Map &&
          (first.containsKey('program_id') ||
              first.containsKey('stage_order') ||
              first.containsKey('order_sequence') ||
              first.containsKey('duration_days'));
      if (looksLikeModule) {
        // module was passed as single-element array -> fetch lessons using id
        _getSavedLessons();
        _fetchModuleContent();
      } else {
        // actual lessons were provided
        moduleContent2 = List<dynamic>.from(widget.moduleContent);
        isLoadingModules = false;
        // Save provided content to prefs for consistency
        _saveProvidedModuleContent();
      }
    } else {
      _getSavedLessons();
      _fetchModuleContent();
    }
  }

  Future<void> _saveProvidedModuleContent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final moduleId = module?['id']?.toString() ?? '';
      await prefs.setString(
        'savedLessons_$moduleId',
        jsonEncode({'data': moduleContent2}),
      );
    } catch (e) {
      // ignore write errors
    }
  }

  void _initializeVideo() {
    //print(module?['video']);
    final videoUrl = module?['video'];
    if (videoUrl != null && videoUrl.isNotEmpty) {
      _videoController = VideoPlayerController.networkUrl(Uri.parse(videoUrl))
        ..initialize().then((_) {
          setState(() {
            _isVideoInitialized = true;
          });
        });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _loadLessonDates() async {
    final prefs = await SharedPreferences.getInstance();
    final moduleId = module?['id']?.toString() ?? '';
    final savedDates = prefs.getString('lesson_dates_$moduleId');
    if (savedDates != null) {
      final Map<String, dynamic> datesMap = jsonDecode(savedDates);
      // setState(() {
      //   lessonCompletionDates = datesMap.map(
      //     (k, v) => MapEntry(int.parse(k), v.toString()),
      //   );
      //   completedLessons = lessonCompletionDates.length;
      // });
    }
    
    // Check if module is completed from API
    final moduleStatus = module?['lock']?.toString();
    //debugPrint('[LessonList] Module lock status: $moduleStatus');
    if (moduleStatus == 'completed') {
      await prefs.setBool('quiz_passed_$moduleId', true);
      setState(() {
        hasPassedQuiz = true;
      });
    } else {
      // Check if quiz has been passed locally
      final quizPassedKey = 'quiz_passed_$moduleId';
      setState(() {
        hasPassedQuiz = prefs.getBool(quizPassedKey) ?? false;
      });
      
      // Also check via API if quiz was already submitted
      _checkQuizStatus();
    }
  }

  void _checkAllLessonsCompleted() {
    // Check if all lessons have lock status 'completed'
    if (lessons.isEmpty) return;
    
    final allCompleted = lessons.every((lesson) => lesson['lock']?.toString() == 'completed');
    //debugPrint('[LessonList] All lessons completed: $allCompleted');
    
    if (allCompleted && module?['lock']?.toString() != 'completed') {
      // Update module lock status locally
      if (module != null) {
        module['lock'] = 'completed';
      }
      setState(() {
        hasPassedQuiz = true;
      });
    }
  }

  Future<void> _saveLessonDate(int lessonIndex) async {
    final prefs = await SharedPreferences.getInstance();
    final moduleId = module?['id']?.toString() ?? '';
    final today = DateTime.now().toIso8601String().split('T')[0];

    lessonCompletionDates[lessonIndex] = today;
    await prefs.setString(
      'lesson_dates_$moduleId',
      jsonEncode(
        lessonCompletionDates.map((k, v) => MapEntry(k.toString(), v)),
      ),
    );
  }

  bool _canAccessLesson(int index, String? lockStatus) {
    // Use lock status from gettrainingcourses API response
    if (lockStatus != null) {
      return lockStatus == 'open' || lockStatus == 'completed';
    }
    
    // Fallback: first lesson always accessible
    return index == 0;
  }

  String _getLessonStatus(int index, String? apiStatus) {
    if (apiStatus == 'completed' || lessonCompletionDates.containsKey(index)) {
      return "Completed";
    }
    if (apiStatus == 'open') {
      return "Available";
    }
    if (apiStatus == 'locked') {
      return "Locked";
    }
    // Fallback to local logic
    return "Available";
  }

  // Called when a lesson is passed in this module
  void _onLessonPassed(int lessonIndex) async {
    await _saveLessonDate(lessonIndex);
    // setState(() {
    //   completedLessons = lessonCompletionDates.length;
    // });
  }

  Future<void> _getSavedLessons() async {
    final prefs = await SharedPreferences.getInstance();
    final moduleId = module?['id']?.toString() ?? '';
    final savedLessons =
        prefs.getString('savedLessons_$moduleId') ?? '{"data":[]}';

    final data = jsonDecode(savedLessons);
    final completedCount = countCompletedLocks(data);
    final moduledata = data['data'] as List;
    setState(() {
      moduleContent2 = moduledata;
      completedLessons = completedCount;
      isLoadingModules = false;
    });
  }

int countCompletedLocks(Map<String, dynamic> response) {
  final List<dynamic> data = response['data'] ?? [];

  return data.where((item) => item['lock'] == 'completed').length;
}

  Future<void> _fetchModuleContent() async {
    final prefs = await SharedPreferences.getInstance();
    final apiKey = prefs.getString('apikey');
    try {
      final moduleId = module?['id']?.toString() ?? '';
      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'gettrainingcourses',
          'moduleid': moduleId,
        },
      );
       //debugPrint('[LessonList] GETting module_id from: $uri');

      final response = await http
          .get(
            uri,
            headers: {
              'Authorization': apiKey ?? '',
            },
          )
          .timeout(const Duration(seconds: 30));

      //  debugPrint('[LessonList] modules API status: ${response.statusCode}');
      //  debugPrint('[LessonList] modules API body: ${response.body}');

      if (response.statusCode == 200) {
        // Save to local storage for offline access
        await prefs.setString('savedLessons_$moduleId', response.body);
        //debugPrint('[LessonList] 💾 Saved lessons to local storage');

        final decoded = jsonDecode(response.body);
        //count the data with lock status complete
      final completedCount = countCompletedLocks(decoded);
        await prefs.setBool('quiz_passed_$moduleId', decoded['quiz_passed'] ?? false);
        setState(() {
        hasPassedQuiz = decoded['quiz_passed']?? false;
        completedLessons = completedCount;
      });

        // Accept both shapes: {"data": [...]} or [...]
        List<dynamic> moduledata = [];
        if (decoded is Map && decoded['data'] is List) {
          moduledata = List<dynamic>.from(decoded['data']);
        } else if (decoded is List) {
          moduledata = List<dynamic>.from(decoded);
        }

        if (mounted) {
          setState(() {
            moduleContent2 = moduledata;
            isLoadingModules = false;
          });
        }
        //debugPrint('[LessonList] loaded ${moduleContent2.length} lessons from API');
        _checkAllLessonsCompleted();
        return;
      } else {
       // debugPrint('[LessonList] non-200 response while fetching module content');
      }
    } catch (e) {
     // debugPrint('[LessonList] error fetching module content: $e');
    } finally {
      if (mounted) setState(() => isLoadingModules = false);
    }
  }

//int completedLessonsX = 0;

  @override
  Widget build(BuildContext context) {
    final progress = lessons.isNotEmpty
        ? completedLessons / lessons.length
        : 0.0;
      

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Module ${widget.currentModuleIndex + 1}",
          style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context, false),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            color: Colors.grey,
            onPressed: () {
               ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Refreshing training data...'),
                          duration: Duration(seconds: 4),
                        ),
                      );
                // Trigger a refresh of the page
                _fetchModuleContent();
            
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              module?['title'],
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            Text(
              module?['description'] ??
                  "Complete this training module to advance your learning.",
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: Colors.grey[700],
                height: 1.6,
              ),
            ),
            const SizedBox(height: 20),
            // Video player
            Container(
              height: 200,
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(12),
              ),
              child: _videoController != null && _isVideoInitialized
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        children: [
                          AspectRatio(
                            aspectRatio: _videoController!.value.aspectRatio,
                            child: VideoPlayer(_videoController!),
                          ),
                          Center(
                            child: IconButton(
                              onPressed: () {
                                setState(() {
                                  if (_videoController!.value.isPlaying) {
                                    _videoController!.pause();
                                  } else {
                                    _videoController!.play();
                                  }
                                });
                              },
                              icon: Icon(
                                _videoController!.value.isPlaying
                                    ? Icons.pause_circle_filled
                                    : Icons.play_circle_filled,
                                size: 60,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.play_circle_outline,
                            size: 60,
                            color: Colors.grey[600],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            module?['video'] != null
                                ? 'Loading Video...'
                                : 'No Video Available',
                            style: GoogleFonts.poppins(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
            ),
            if (_videoController != null && _isVideoInitialized)
              Container(
                margin: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Text(
                      '${_formatDuration(_videoController!.value.position)} / ${_formatDuration(_videoController!.value.duration)}',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        value: _videoController!.value.position.inSeconds
                            .toDouble(),
                        max: _videoController!.value.duration.inSeconds
                            .toDouble(),
                        onChanged: (value) {
                          _videoController!.seekTo(
                            Duration(seconds: value.toInt()),
                          );
                        },
                        activeColor: primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Lessons Completed",
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  "$completedLessons/${lessons.length}",
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Gradient progress visual (uses ShaderMask)
           
            Stack(
              children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                value: progress,
                minHeight: 12,
                backgroundColor: Colors.grey[300],
                valueColor: AlwaysStoppedAnimation(primaryColor),
                ),
              ),
              Positioned.fill(
                child: Center(
                child: Text(
                  "${progress.isFinite ? (progress * 100).toStringAsFixed(0) : '0'}%",
                  style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  ),
                ),
                ),
              ),
              ],
            ),
            const SizedBox(height: 20),

            // Lessons list
            lessons.isEmpty
                ? Container(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      "No lessons available for this module yet.",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                : ListView.separated(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: lessons.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final lesson = lessons[index];
                      final isDone = lessonCompletionDates.containsKey(index);
                      final isUnlocked = _canAccessLesson(index, lesson['lock']?.toString());
                    // completedLessonsX += lesson['lock']=='completed'?1:0;
                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          title: Text(
                            lesson['title'] ?? 'Lesson ${index + 1}',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            _getLessonStatus(index, lesson['lock']?.toString()),
                            style: GoogleFonts.poppins(
                              color: isDone
                                  ? Colors.green[700]
                                  : isUnlocked
                                  ? Colors.grey[700]
                                  : Colors.grey,
                            ),
                          ),
                          trailing: lesson['lock']?.toString() == 'completed'
                              ? const Icon(
                                  Icons.check_circle,
                                  color: Colors.green,
                                )
                              : lesson['lock']?.toString() == 'open'
                              ? Icon(
                                  Icons.play_circle_fill,
                                  color: primaryColor,
                                )
                              : Icon(Icons.lock, color: Colors.grey),
                          onTap: isUnlocked
                              ? () async {
                                  // navigate to lesson screen and await whether the lesson was passed (true)
                                  final passed = await Navigator.push<bool>(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => LessonScreen(
                                        lessonIndex: index,
                                        currentModuleIndex:
                                            widget.currentModuleIndex,
                                        totalModules: widget.totalModules,
                                        lessonData: lesson,
                                        moduleData: module,
                                      ),
                                    ),
                                  );

                                  // If child returned true -> lesson passed: refresh data
                                  if (passed == true) {
                                    _onLessonPassed(index);
                                    _fetchModuleContent(); // Refresh lesson data
                                  }
                                }
                              : null,
                        ),
                      );
                    },
                  ),
            const SizedBox(height: 20),
            // Take Quiz Button
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                style: (hasPassedQuiz)
                    ? ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        minimumSize: const Size.fromHeight(60),
                      )
                    : (completedLessons >= lessons.length
                        ? ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            minimumSize: const Size.fromHeight(60),
                          )
                        : ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey[300],
                            foregroundColor: Colors.grey[600],
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            minimumSize: const Size.fromHeight(60),
                          )),
                onPressed: (completedLessons >= lessons.length && !hasPassedQuiz)
                    ? () async {
                        // Navigate to quiz for the module
                        final passed = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => QuizScreen(
                              currentModuleIndex: widget.currentModuleIndex,
                              totalModules: widget.totalModules,
                              lessonIndex:
                                  0, // Use first lesson for module quiz
                              lessonData: lessons.isNotEmpty
                                  ? lessons[0]
                                  : null,
                              moduleData: module,
                            ),
                          ),
                        );

                        if (passed == true) {
                          // Quiz passed - save status and sync with API
                          final prefs = await SharedPreferences.getInstance();
                          final moduleId = module?['id']?.toString() ?? '';
                          await prefs.setBool('quiz_passed_$moduleId', true);
                          
                          // Sync module completion with API
                        //  await _syncModuleCompletion();
                          
                          setState(() {
                            hasPassedQuiz = true;
                          });
                          Navigator.pop(context, true);
                        } else if (passed == false) {
                          // Quiz failed - show message
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                "Quiz not passed. Please review the lessons and try again.",
                              ),
                              backgroundColor: Colors.red,
                            ),
                          );
                        }
                      }
                    : null,
                child: Text(
              //    (hasPassedQuiz || module?['lock']?.toString() == 'completed')
                  (hasPassedQuiz)
                      ? "Quiz Completed ✓"
                      : completedLessons >= lessons.length
                      ? "Take Quiz"
                      : "Complete all lessons to unlock quiz",
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkQuizStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');
      final userData = prefs.getString('userData') ?? '';
      if (apiKey == null || userData.isEmpty) return;

      final userMap = jsonDecode(userData);
      final userId = userMap['id'];
      final moduleId = module?['id']?.toString() ?? '';

      // Get stored quiz results - only proceed if quiz was taken
      final quizResultsKey = 'quiz_results_$moduleId';
      final storedResults = prefs.getString(quizResultsKey);
      if (storedResults == null) return; // No quiz taken yet
      
      final results = jsonDecode(storedResults);
      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'examcompletion',
          'user_id': userId.toString(),
          'module_id': moduleId,
          'score': results['score']?.toString() ?? '',
          'total_questions': results['total_questions']?.toString() ?? '',
          'correct_answers': results['correct_answers']?.toString() ?? '',
          'status': 'passed',
        },
      );
      //debugPrint('[LessonList] Exam completion check API: $uri');
      final response = await http.get(
        uri,
        headers: {
          'Authorization': apiKey,
        },
      ).timeout(Duration(seconds: 5));
      //debugPrint('[LessonList] Exam completion API status: ${response.statusCode}');
      //debugPrint('[LessonList] Exam completion API body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Only mark as passed if user has actually completed lessons AND quiz was submitted
        if (data['message']?.contains('already submitted') == true && completedLessons > 0) {
          await prefs.setBool('quiz_passed_$moduleId', true);
          if (mounted) {
            setState(() {
              hasPassedQuiz = true;
            });
          }
        }
      }
    } catch (e) {
      //print('Error checking quiz status: $e');
    }
  }

  Future<void> _syncModuleCompletion() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');
      final userData = prefs.getString('userData') ?? '';
      if (apiKey == null || userData.isEmpty) return;

      final userMap = jsonDecode(userData);
      final userId = userMap['id'];
      final moduleId = module?['id']?.toString() ?? '';

      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'coursecompletion',
          'user_id': userId.toString(),
          'module_id': moduleId,
          'status': 'completed',
        },
      );
      final response = await http.get(
        uri,
        headers: {
          'Authorization': apiKey,
        },
      ).timeout(Duration(seconds: 10));

      //print('Module completion sync: ${response.statusCode}');
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        //print('Module completion response: ${data['message']}');
        
        // Update local unlocked modules based on API response
        if (data['unlocked_modules'] != null) {
          await prefs.setInt('unlockedModules', data['unlocked_modules']);
        } else {
          // Fallback: unlock next module locally
          final currentUnlocked = prefs.getInt('unlockedModules') ?? 1;
          final nextModule = widget.currentModuleIndex + 2;
          if (nextModule > currentUnlocked) {
            await prefs.setInt('unlockedModules', nextModule);
          }
        }
      }
    } catch (e) {
      //print('Error syncing module completion: $e');
      // Fallback: unlock next module locally
      final prefs = await SharedPreferences.getInstance();
      final currentUnlocked = prefs.getInt('unlockedModules') ?? 1;
      final nextModule = widget.currentModuleIndex + 2;
      if (nextModule > currentUnlocked) {
        await prefs.setInt('unlockedModules', nextModule);
      }
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }
}
