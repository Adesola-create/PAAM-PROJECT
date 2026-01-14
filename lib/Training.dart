import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants.dart';
import 'lesson_list.dart';

class TrainingPage extends StatefulWidget {
  const TrainingPage({super.key});

  @override
  State<TrainingPage> createState() => _TrainingPageState();

  // Static methods for logging actions locally
  static Future<void> logTrainingAccess(String trainingId) async {
    final prefs = await SharedPreferences.getInstance();
    final actions = prefs.getStringList('pending_actions') ?? [];
    actions.add(
      jsonEncode({
        'type': 'training_access',
        'training_id': trainingId,
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );
    await prefs.setStringList('pending_actions', actions);
  }

  static Future<void> logLessonCompletion(
    String moduleId,
    String lessonId,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final actions = prefs.getStringList('pending_actions') ?? [];
    actions.add(
      jsonEncode({
        'type': 'lesson_completion',
        'module_id': moduleId,
        'lesson_id': lessonId,
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );
    await prefs.setStringList('pending_actions', actions);
  }

  static Future<void> logExamCompletion(
    String moduleId,
    double score,
    int totalQuestions,
    int correctAnswers,
    String status,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final actions = prefs.getStringList('pending_actions') ?? [];
    actions.add(
      jsonEncode({
        'type': 'exam_completion',
        'module_id': moduleId,
        'score': score,
        'total_questions': totalQuestions,
        'correct_answers': correctAnswers,
        'status': status,
        'timestamp': DateTime.now().toIso8601String(),
      }),
    );
    await prefs.setStringList('pending_actions', actions);
  }
}

class _TrainingPageState extends State<TrainingPage> {
  int unlockedModules = 1;
  int completedModules = 0;

  String? selectedTraining;
  List<dynamic> trainings = [];
  List<dynamic> modules = [];
  bool isLoading = true;
  bool isRefreshing = false;
  dynamic selectedTrainingData;
  dynamic selectedModule;

  @override
  void initState() {
    super.initState();
    _loadUnlockedModules();
    _fetchTrainings();
    _startAutoSync();
  }

  void _startAutoSync() {
    Future.delayed(Duration(seconds: 30), () {
      if (mounted) {
        _syncPendingActions();
        _startAutoSync();
      }
    });
  }

  Future<void> _loadUnlockedModules() async {
    final prefs = await SharedPreferences.getInstance();

    // Load from local storage first
    setState(() {
      unlockedModules = prefs.getInt('unlockedModules') ?? 1;
    });

    // Sync with API
    await _syncProgressWithAPI();
  }

  Future<void> _syncProgressWithAPI() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');
      final userData = prefs.getString('userData') ?? '';
      if (apiKey == null || userData.isEmpty) return;

      //final userMap = jsonDecode(userData);
      //final userId = userMap['id'];

      final uri = Uri.parse(
        'https://v1.paamintl.org/user',
      ).replace(queryParameters: {'endpoint': 'syncprogress'});
      final response = await http
          .get(uri, headers: {'Authorization': apiKey})
          .timeout(Duration(seconds: 10));

      //print('🔄 SYNC: API response status: ${response.statusCode}');
      //print('🔄 SYNC: API response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data != null &&
            data is Map<String, dynamic> &&
            data['status'] == 'success' &&
            data['unlocked_modules'] != null) {
          final serverUnlocked = data['unlocked_modules'];
          final localUnlocked = prefs.getInt('unlockedModules') ?? 1;
          //print('🔄 SYNC: Local: $localUnlocked, Server: $serverUnlocked');

          if (serverUnlocked != localUnlocked) {
            //print('🔄 SYNC: ✅ Updating progress');
            await prefs.setInt('unlockedModules', serverUnlocked);
            if (mounted) {
              setState(() {
                unlockedModules = serverUnlocked;
              });
            }
          } else {
            //print('🔄 SYNC: ✅ Already in sync');
          }
        }
      }
    } catch (e) {}
  }

  int countCompletedLocks(Map<String, dynamic>? response) {
    if (response == null) return 0;
    final List<dynamic> data = response['modules'] ?? [];
    return data
        .where((item) => item != null && item['lock'] == 'completed')
        .length;
  }

  Future<void> _fetchTrainings() async {
    //print('🚀 [Training] _fetchTrainings() called');
    setState(() {
      isLoading = true;
    });

    final prefs = await SharedPreferences.getInstance();

    // Get user ID for user-specific storage
    String userId = '';
    final userData = prefs.getString('userData') ?? '';
    if (userData.isNotEmpty) {
      final userMap = jsonDecode(userData);
      userId = userMap['id']?.toString() ?? '';
    }

    // Load from local storage first for offline access
    final savedTrainings = prefs.getString('savedTrainings_$userId');
    if (savedTrainings != null && savedTrainings.isNotEmpty) {
      try {
        final data = jsonDecode(savedTrainings);
        if (data != null &&
            data is Map<String, dynamic> &&
            data['status'] == 'success' &&
            data['data'] != null) {
          setState(() {
            trainings = data['data'];
            isLoading = false;
          });
          //print('📱 Loaded trainings from local storage for user $userId');
        }
      } catch (e) {
        //print('❌ Error loading from local storage: $e');
      }
    }

    // Silently refresh from network and update cache if successful
    try {
      final apiKey = prefs.getString('apikey');
      final userData = prefs.getString('userData') ?? '';

      if (userData.isNotEmpty) {
        final userMap = jsonDecode(userData);
        userId = userMap['id']?.toString() ?? '';
      }

      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'gettraining',
          if (userId.isNotEmpty) 'user_id': userId,
        },
      );

      final headers = {
        'Content-Type': 'application/json',
        'Authorization': apiKey ?? '',
      };

      final response = await http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 60));

      // print('🔄 REFRESH: API response status: ${response.statusCode}');
      // print('🔄 REFRESH: API response body: ${response.body}');

      // Debug: Print detailed API response structure
      // if (response.statusCode == 200) {
      //   final data = jsonDecode(response.body);
      //   prefs.setString('savedTrainings', response.body);
      //   //debugPrint('[Training] Full API Response: $data');
      //   if (data['data'] != null) {
      //     for (int i = 0; i < data['data'].length; i++) {
      //       var training = data['data'][i];

      //       if (training['modules'] != null) {
      //         for (int j = 0; j < training['modules'].length; j++) {
      //           var module = training['modules'][j];
      //           //debugPrint('[Training] Module $j: ${module['title']}, Lock: ${module['lock']}, All keys: ${module.keys}');
      //         }
      //       }
      //     }
      //   }
      // }

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data != null &&
            data is Map<String, dynamic> &&
            data['status'] == 'success' &&
            data['data'] != null) {
          // Save to local storage for offline access
          await prefs.setString('savedTrainings_$userId', response.body);
          //print('💾 Saved trainings to local storage for user $userId');

          // Update UI
          if (mounted) {
            setState(() {
              trainings = data['data'];
              isLoading = false;
            });
          }
        } else {
          if (mounted && trainings.isEmpty) {
            setState(() {
              isLoading = false;
            });
          }
        }
      } else {
        if (mounted && trainings.isEmpty) {
          setState(() {
            isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted && trainings.isEmpty) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  // All module and content fetching is now handled by the single API call above.

  void _showLeadershipModal() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.workspace_premium,
                  color: Colors.purple,
                  size: 80,
                ),
                const SizedBox(height: 15),
                Text(
                  "🎉 All Modules Completed!",
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "You've successfully completed all training modules. You're now eligible for Leadership Training.",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(fontSize: 16),
                ),
                const SizedBox(height: 20),
                LinearProgressIndicator(
                  value: 1.0,
                  minHeight: 12,
                  backgroundColor: Colors.grey[300],
                  color: Colors.purple,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () async {
                    // Attempt to request certificate generation on the backend
                    await _generateCertificate();
                    Navigator.pop(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    "Move to incubation stage",
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _generateCertificate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');
      final userData = prefs.getString('userData') ?? '';
      if (apiKey == null || userData.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to request certificate: not logged in'),
          ),
        );
        return;
      }

      final userMap = jsonDecode(userData);
      final userId = userMap['id'];
      final programId = selectedTrainingData?['id']?.toString() ?? '';

      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'certificategeneration',
          'program_id': programId,
          'user_id': userId.toString(),
        },
      );
      final response = await http
          .get(uri, headers: {'Authorization': apiKey})
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Certificate generation requested successfully'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Certificate request failed (${response.statusCode})',
            ),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Certificate request error')));
    }
  }

  Future<void> _syncPendingActions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');
      final userData = prefs.getString('userData') ?? '';
      if (apiKey == null || userData.isEmpty) return;

      final userMap = jsonDecode(userData);
      final userId = userMap['id'];
      final actions = prefs.getStringList('pending_actions') ?? [];
      final syncedActions = <String>[];

      for (String actionStr in actions) {
        try {
          final action = jsonDecode(actionStr);
          bool synced = false;

          switch (action['type']) {
            case 'lesson_completion':
              synced = await _syncLessonCompletion(apiKey, userId, action);
              break;
            case 'exam_completion':
              synced = await _syncExamCompletion(apiKey, userId, action);
              break;
          }

          if (synced) {
            syncedActions.add(actionStr);
          }
        } catch (e) {
          // Skip invalid actions
        }
      }

      // Remove synced actions
      if (syncedActions.isNotEmpty) {
        final remainingActions = actions
            .where((a) => !syncedActions.contains(a))
            .toList();
        await prefs.setStringList('pending_actions', remainingActions);
        //print('Synced ${syncedActions.length} pending actions');
      }
    } catch (e) {
      // Silent sync failure
    }
  }

  Future<bool> _syncLessonCompletion(
    String apiKey,
    int userId,
    Map<String, dynamic> action,
  ) async {
    try {
      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'markasread',
          'user_id': userId.toString(),
          'lesson_id': action['lesson_id'],
        },
      );
      final response = await http
          .get(uri, headers: {'Authorization': apiKey})
          .timeout(Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  Future<bool> _syncExamCompletion(
    String apiKey,
    int userId,
    Map<String, dynamic> action,
  ) async {
    try {
      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'examcompletion',
          'user_id': userId.toString(),
          'module_id': action['module_id'],
          'score': action['score'].toString(),
          'total_questions': action['total_questions'].toString(),
          'correct_answers': action['correct_answers'].toString(),
          'status': action['status'],
        },
      );
      final response = await http
          .get(uri, headers: {'Authorization': apiKey})
          .timeout(Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  void _openModule(int index) async {
    final totalModules = modules.length;
    final module = modules[index];
    //debugPrint('[Training] Opening module: ${module['title']}, Lock: ${module['lock']}');

    // Log training access
    await TrainingPage.logTrainingAccess(
      selectedTrainingData?['id']?.toString() ?? '',
    );

    List<dynamic> moduleLessons = [];
    try {
      final possible =
          module['lessons'] ??
          module['courses'] ??
          module['training_courses'] ??
          module['module_lessons'];
      if (possible is List && possible.isNotEmpty) {
        moduleLessons = List<dynamic>.from(possible);
      } else {
        moduleLessons = [module];
      }
    } catch (_) {
      moduleLessons = [module];
    }

    final completed = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LessonList(
          currentModuleIndex: index,
          totalModules: totalModules,
          moduleData: module,
          moduleContent: moduleLessons,
          trainingTitle: selectedTrainingData?['title'] ?? 'Training Program',
        ),
      ),
    );
    if (completed == true) {
      await _fetchTrainings();
      await _syncProgressWithAPI();

      final prefs = await SharedPreferences.getInstance();
      final newUnlockedCount = prefs.getInt('unlockedModules') ?? 1;

      if (index + 1 <= totalModules && newUnlockedCount > unlockedModules) {
        setState(() => unlockedModules = newUnlockedCount);
      } else if (index + 1 == totalModules) {
        _showLeadershipModal();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalModules = modules.isNotEmpty ? modules.length : 5;
    double progress = 0.0;
    if (totalModules > 0) {
      progress = countCompletedLocks(selectedTrainingData) / totalModules;
    }

    return Scaffold(
      appBar: AppBar(
        leading: selectedTraining != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => selectedTraining = null),
              )
            : null,
        actions: [
          if (selectedTraining != null)
            IconButton(
              icon: isRefreshing
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(Icons.refresh),
              onPressed: isRefreshing
                  ? null
                  : () async {
                      setState(() => isRefreshing = true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Refreshing training data...'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                      await _fetchTrainings();
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => TrainingPage()),
                      );
                      if (selectedTraining != null) {
                        await _syncProgressWithAPI();
                      }
                      setState(() => isRefreshing = false);
                    },
            ),
        ],
      ),
      body: selectedTraining == null
          ? RefreshIndicator(
              onRefresh: _fetchTrainings,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Training\n& Development",
                        style: GoogleFonts.poppins(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        "Grow in faith and leadership through our comprehensive training modules. Choose your path and begin your spiritual journey today.",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.grey[600],
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        "Select unlocked training to begin:",
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[800],
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (trainings.isEmpty)
                        Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.school_outlined,
                                size: 64,
                                color: primaryColor,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No training programs available',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Pull down to refresh or tap the button below',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _fetchTrainings,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                ),
                                child: Text(
                                  'Load Training Programs',
                                  style: TextStyle(color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...trainings.map((training) {
                          final titleStr = (training['title'] ?? '').toString();
                          final isLeadership = titleStr.toLowerCase().contains(
                            'leadership',
                          );
                          final lockStatus = training['lock']?.toString();
                          final isCompleted = lockStatus == 'completed';
                          final isOpen = lockStatus == 'open';
                          final isLocked = lockStatus == 'locked';
                          final canAccess = isCompleted || isOpen;
                          final iconColor = isCompleted
                              ? Colors.green
                              : (isOpen
                                    ? (isLeadership
                                          ? Colors.purple
                                          : Colors.pink)
                                    : Colors.grey);

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: isCompleted
                                      ? Colors.green
                                      : (isOpen ? primaryColor : Colors.grey),
                                  width: 1.5,
                                ),
                              ),
                              child: ListTile(
                                enabled: canAccess,
                                leading: Icon(
                                  isLeadership
                                      ? Icons.leaderboard
                                      : Icons.school,
                                  color: iconColor,
                                ),
                                title: Text(
                                  training['title'] ?? 'Training Program',
                                  style: GoogleFonts.poppins(
                                    color: canAccess
                                        ? Colors.black
                                        : Colors.grey,
                                  ),
                                ),
                                subtitle: Text(
                                  training['description'] ??
                                      'Training Description',
                                  style: GoogleFonts.poppins(
                                    color: canAccess
                                        ? Colors.black54
                                        : Colors.grey,
                                  ),
                                ),
                                trailing: isCompleted
                                    ? const Icon(
                                        Icons.check_circle,
                                        color: Colors.green,
                                      )
                                    : (isOpen
                                          ? Icon(
                                              Icons.play_circle_fill,
                                              color: primaryColor,
                                            )
                                          : const Icon(
                                              Icons.lock,
                                              color: Colors.grey,
                                            )),
                                onTap: canAccess
                                    ? () {
                                        selectedTrainingData = training;
                                        modules = training['modules'] ?? [];
                                        setState(() {
                                          selectedTraining =
                                              training['title'] ?? '';
                                        });
                                      }
                                    : null,
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "${selectedTrainingData?['title'] ?? 'Training Program'}",
                                style: GoogleFonts.poppins(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                  height: 1.2,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                "Welcome to the ${selectedTrainingData?['title'] ?? 'Training Program'}! "
                                "Here you'll gain spiritual insights and practical steps to strengthen your journey. "
                                "Complete each module to unlock the next.",
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  color: Colors.grey[600],
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Training Progress: ${countCompletedLocks(selectedTrainingData)} of $totalModules Modules",
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[800],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      minHeight: 10,
                                      backgroundColor: Colors.grey.shade300,
                                      color: primaryColor,
                                    ),
                                  ),
                                  Text(
                                    "${progress.isFinite ? (progress * 100).toStringAsFixed(0) : '0'}%",
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Text(
                            "Modules",
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                        ),

                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: modules.length,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemBuilder: (context, index) {
                            final module = modules[index];
                            final lockStatus = module['lock']?.toString();
                            final isCompleted = lockStatus == 'completed';
                            final isOpen = lockStatus == 'open';
                            final isLocked = lockStatus == 'locked';
                            final canAccess = isCompleted || isOpen;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: isCompleted
                                      ? Colors.green
                                      : (isOpen ? Colors.pink : Colors.grey),
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 3,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                title: Text(
                                  module['title'] ?? 'Module Title',
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: canAccess
                                        ? Colors.black
                                        : Colors.grey,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      module['description'] ??
                                          'Module Description',
                                      style: GoogleFonts.poppins(
                                        fontSize: 13,
                                        color: canAccess
                                            ? Colors.black54
                                            : Colors.grey,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                  ],
                                ),
                                trailing: Icon(
                                  isCompleted
                                      ? Icons.check_circle
                                      : (isOpen
                                            ? Icons.play_circle_fill
                                            : Icons.lock),
                                  color: isCompleted
                                      ? Colors.green
                                      : (isOpen ? Colors.pink : Colors.grey),
                                  size: 24,
                                ),
                                onTap: canAccess
                                    ? () => _openModule(index)
                                    : null,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: ElevatedButton(
                    onPressed: unlockedModules < totalModules
                        ? () => _openModule(unlockedModules - 1)
                        : _showLeadershipModal,
                    style: shortButtonStyle1,
                    child: Text(
                      unlockedModules < totalModules
                          ? "Continue Training"
                          : "Complete Training",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
