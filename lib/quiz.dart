// quiz.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'constants.dart';
import 'Training.dart';

class QuizScreen extends StatefulWidget {
  final int currentModuleIndex;
  final int totalModules;
  final int lessonIndex;
  final dynamic lessonData;
  final dynamic moduleData;

  const QuizScreen({
    super.key,
    required this.currentModuleIndex,
    required this.totalModules,
    required this.lessonIndex,
    this.lessonData,
    this.moduleData,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<dynamic> quizzes = [];
  bool isLoading = true;
  int currentQuestionIndex = 0;
  int? selectedAnswerIndex;
  int score = 0;
  int passMark = 80;

  @override
  void initState() {
    super.initState();
    _fetchQuizzes();
  }

  Future<void> _fetchQuizzes() async {
    if (widget.lessonData == null || widget.moduleData == null) {
      setState(() {
        isLoading = false;
      });
      return;
    }

    final moduleId = widget.moduleData['id'];
    //print('Fetching quizzes for module ID: $moduleId');

    // Check cache first
    final prefs = await SharedPreferences.getInstance();

    // Get user ID for user-specific storage
    final userData = prefs.getString('userData') ?? '';
    String userId = '';
    if (userData.isNotEmpty) {
      final userMap = jsonDecode(userData);
      userId = userMap['id']?.toString() ?? '';
    }
    
    // Load from local storage first
    final savedQuiz = prefs.getString('savedQuiz_${userId}_$moduleId');
    if (savedQuiz != null) {
      try {
        final data = jsonDecode(savedQuiz);
        if (data['status'] == 'success') {
          final quizData = data['data'] ?? [];
          final pass = data['passmark'];
          setState(() {
            quizzes = quizData;
            passMark = pass;
            isLoading = false;
          });
         // print('📱 Loaded quiz from local storage for user $userId');
        }
      } catch (e) {
        //print('❌ Error loading quiz from local storage: $e');
      }
    }
    
    try {
      // Get user's API key
      final apiKey = prefs.getString('apikey') ?? '';

      final response = await http
          .get(
            Uri.parse('https://v1.paamintl.org/user?endpoint=getquizquestions&module_id=$moduleId'),
            headers: {
              'Authorization': apiKey,
            },
          )
          .timeout(Duration(seconds: 10));
      if (response.statusCode == 200) {
        // Save to local storage for offline access
        await prefs.setString('savedQuiz_${userId}_$moduleId', response.body);
        //print('💾 Saved quiz to local storage for user $userId');
        
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          final quizData = data['data'] ?? [];
          final pass = data['passmark'];

          setState(() {
            quizzes = quizData;
            passMark = pass;
            isLoading = false;
          });
        } else {
          setState(() {
            isLoading = false;
          });
        }
      } else {
        setState(() {
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _onSelect(int? val) {
    setState(() {
      selectedAnswerIndex = val;
    });
  }

  void _submitOrNext() {
    if (selectedAnswerIndex == null || quizzes.isEmpty) return;

    if (currentQuestionIndex == quizzes.length - 1) {
      _showSubmitConfirmation();
    } else {
      _processAnswer();
    }
  }

  void _showSubmitConfirmation() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Submit Quiz', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Text('Are you sure you want to submit your quiz?', style: GoogleFonts.poppins()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _processAnswer();
              _finishQuiz();
            },
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            child: Text('Submit', style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _processAnswer() {
    if (selectedAnswerIndex == null) return;
    
    final currentQuiz = quizzes[currentQuestionIndex];
    final correctAnswer = currentQuiz['correct_answer'];
    const Map<String, String> _letterToField = {
      'a': 'option_a',
      'b': 'option_b',
      'c': 'option_c',
      'd': 'option_d',
    };

    final List<String> availableLetters = [];
    _letterToField.forEach((letter, field) {
      final text = (currentQuiz[field] ?? '').toString().trim();
      if (text.isNotEmpty) availableLetters.add(letter);
    });

    if (selectedAnswerIndex! < availableLetters.length) {
      final selectedOption = availableLetters[selectedAnswerIndex!];
      if (selectedOption == correctAnswer) {
        score++;
      }
    }

    if (currentQuestionIndex < quizzes.length - 1) {
      setState(() {
        currentQuestionIndex++;
        selectedAnswerIndex = null;
      });
    }
  }

  void _finishQuiz() {
    double percentScore = (score / quizzes.length) * 100;
    final passed = percentScore >= passMark;
    _logExamCompletion(score, quizzes.length, score)
        .then((_) {
          if (mounted) _showResultModal(passed);
        })
        .catchError((e) {
          //print('Error logging exam completion: $e');
          if (mounted) _showResultModal(passed);
        });
  }

  Future<void> _logExamCompletion(
    int score,
    int totalQuestions,
    int correctAnswers,
  ) async {
        print('objective completed with score: $score/$totalQuestions');

    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');
      final userData = prefs.getString('userData') ?? '';
      if (apiKey == null || userData.isEmpty) {
        return;
      }

      final userMap = jsonDecode(userData);
      final userId = userMap['id'];
      final moduleId = widget.moduleData?['id']?.toString() ?? '';
      double percentScore = (score / totalQuestions) * 100;
      final passedx = percentScore >= passMark ? 'passed' : 'failed';

      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'examcompletion',
          'user_id': userId.toString(),
          'module_id': moduleId,
          'score': percentScore.toString(),
          'total_questions': totalQuestions.toString(),
          'correct_answers': correctAnswers.toString(),
          'status': 'passed',
        },
      );
      
      final response = await http
          .get(
            uri,
            headers: {
              'Authorization': apiKey,
            },
          )
          .timeout(Duration(seconds: 10));

      // Store quiz results for later retrieval
      final quizResultsKey = 'quiz_results_$moduleId';
      await prefs.setString(quizResultsKey, jsonEncode({
        'score': percentScore,
        'total_questions': totalQuestions,
        'correct_answers': correctAnswers,
        'status': passedx
      }));

      // Log exam completion locally for offline sync
      await TrainingPage.logExamCompletion(moduleId, percentScore, totalQuestions, correctAnswers, passedx);
      

      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
      } else {
      }
    } catch (e) {
    //  print('Error in _logExamCompletion: $e');
    }
  }

  void _showResultModal(bool passed) {
    if (!mounted) return;
    double q = 100 * score / quizzes.length;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final isLastLesson =
            widget.lessonIndex ==
            4; // if each module has 5 lessons (match LessonList)
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  passed ? Icons.emoji_events : Icons.error_outline,
                  size: 72,
                  color: passed ? Colors.green : Colors.red,
                ),
                const SizedBox(height: 12),
                Text(
                  passed ? "Congratulations!" : "Try Again",
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  passed
                      ? "You passed the quiz ($score/${quizzes.length}).\n Your score is ${q.toStringAsFixed(1)}% \nPass Mark is $passMark%"
                      : "You scored $score/${quizzes.length}.\n Your score is ${q.toStringAsFixed(1)}% \nPass Mark is $passMark% \nReview the lesson and try again.",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: passed ? Colors.green : Colors.red,
                    ),
                    onPressed: () {
                      Navigator.pop(ctx); // close dialog
                      // pop QuizScreen returning pass/fail result to the caller (LessonScreen)
                      Navigator.pop(context, passed);
                    },
                    child: Text(
                      passed
                          ? (isLastLesson ? "Finish Module" : "Proceed")
                          : "Back to Lesson",
                      style: GoogleFonts.poppins(color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (!passed)
                  TextButton(
                    onPressed: () {
                      Navigator.pop(ctx); // close modal
                      // reset quiz to let user try again
                      setState(() {
                        currentQuestionIndex = 0;
                        selectedAnswerIndex = null;
                        score = 0;
                      });
                    },
                    child: Text(
                      "Retry Quiz",
                      style: GoogleFonts.poppins(color: primaryColor),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            "Quiz — Lesson ${widget.lessonIndex + 1}",
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (quizzes.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: Text(
            "Quiz — Lesson ${widget.lessonIndex + 1}",
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.quiz, size: 80, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(
                "No quiz available for this lesson",
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  color: Colors.grey[600],
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: primaryButtonStyle,
                child: Text(
                  "Continue",
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final currentQuiz = quizzes[currentQuestionIndex] ?? {};
    final question = (currentQuiz['question'] ?? '').toString();

    // Build a list of available options (letter -> text) and skip empty ones.
    const Map<String, String> _letterToField = {
      'a': 'option_a',
      'b': 'option_b',
      'c': 'option_c',
      'd': 'option_d',
    };

    final List<MapEntry<String, String>> displayedOptions = [];
    _letterToField.forEach((letter, field) {
      final text = (currentQuiz[field] ?? '').toString().trim();
      if (text.isNotEmpty) displayedOptions.add(MapEntry(letter, text));
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (currentQuestionIndex > 0 || selectedAnswerIndex != null) {
          final shouldExit = await _showExitConfirmation();
          if (shouldExit && context.mounted) {
            Navigator.pop(context);
          }
        } else {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            "Module Quiz",
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
          ),
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () async {
              if (currentQuestionIndex > 0 || selectedAnswerIndex != null) {
                final shouldExit = await _showExitConfirmation();
                if (shouldExit) Navigator.pop(context);
              } else {
                Navigator.pop(context);
              }
            },
          ),
        ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(
              value: (currentQuestionIndex + 1) / quizzes.length,
              minHeight: 8,
              backgroundColor: Colors.grey[300],
              color: primaryColor,
            ),
            const SizedBox(height: 16),
            Text(
              "Question ${currentQuestionIndex + 1} of ${quizzes.length}",
              style: GoogleFonts.poppins(color: Colors.grey[700]),
            ),
            const SizedBox(height: 8),
            Text(
              question,
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            ...displayedOptions.asMap().entries.map((entry) {
              final i = entry.key;
              final pair = entry.value; // MapEntry(letter, text)
              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                margin: const EdgeInsets.only(bottom: 8),
                child: RadioListTile<int>(
                  title: Text(pair.value, style: GoogleFonts.poppins()),
                  value: i,
                  groupValue: selectedAnswerIndex,
                  onChanged: _onSelect,
                  activeColor: primaryColor,
                ),
              );
            }).toList(),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: selectedAnswerIndex == null ? null : _submitOrNext,
                style: primaryButtonStyle,
                child: Text(
                  currentQuestionIndex == quizzes.length - 1
                      ? "Submit"
                      : "Next",
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<bool> _showExitConfirmation() async {
    return await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Exit Quiz', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        content: Text('Do you want to submit your current progress or exit without submitting?', style: GoogleFonts.poppins()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx, true);
              if (selectedAnswerIndex != null) {
                _processAnswer();
              }
              _finishQuiz();
            },
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            child: Text('Submit & Exit', style: GoogleFonts.poppins(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;
  }
}
