import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'Training.dart';
import 'meetings.dart';
//import 'give_screen.dart';
import 'more.dart';
import 'resources.dart';
import 'constants.dart';
import 'notifications.dart';
import 'devotional_screen.dart';
import 'ai_guidance_screen.dart';
import 'services/api_service.dart';
import 'services/local_storage_service.dart';
import 'FocusOfTheDayScreen.dart';
import 'event_details_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _currentIndex = 0;

  // List of pages for bottom navigation
  final List<Widget> _pages = [
    DashboardHome(), // Home dashboard UI
    TrainingPage(), // Training screen
    ResourcesScreen(), // Community screen
    AIGuidanceScreen(), // AI Apostle
    MoreScreen(), // More options screen
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: primaryColor,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.school), label: "Training"),
          BottomNavigationBarItem(icon: Icon(Icons.church), label: "Resources"),
          BottomNavigationBarItem(
            icon: Icon(Icons.smart_toy),
            label: "AI Apostle",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.menu), label: "More"),
        ],
      ),
    );
  }
}

// ---------------------- HOME SCREEN ----------------------
class DashboardHome extends StatefulWidget {
  const DashboardHome({super.key});

  @override
  State<DashboardHome> createState() => _DashboardHomeState();
}

class _DashboardHomeState extends State<DashboardHome> {
  String _userName = "User";
  double _trainingProgress = 0.0;
  bool _isLoadingProgress = false;
  List<Map<String, dynamic>> _upcomingEvents = [];
  bool _isLoadingEvents = true;
  List<Map<String, dynamic>> _newMembers = [];
  bool _isLoadingMembers = true;
  bool _isLoadingPrayerFocus = true;
  bool _isLoadingVerse = true;
  bool _isLoadingSpotlight = true;
  bool _isVerseFavorited = false;
  late LocalStorageService _storageService;
  Map<String, dynamic>? _todayVerse;
  Map<String, dynamic>? _prayerFocus;
  Map<String, dynamic>? _communitySpotlight;
  List<Map<String, dynamic>> _allVerses = [];
  List<Map<String, dynamic>> _allPrayerFocus = [];
  List<Map<String, dynamic>> _allCommunitySpotlight = [];
  int _currentVerseIndex = 0;
  int _currentPrayerIndex = 0;
  int _currentSpotlightIndex = 0;
  int _verseDayNumber = 0;
  int _verseDayTotal = 0;
  Set<String> _favoriteVerses = {};
  List<Map<String, dynamic>> _unreadNotifications = [];
  Timer? _dailyRefreshTimer;

  @override
  void initState() {
    super.initState();
    _initializeData();
    _setupDailyRefresh();
    _fetchVerseOfTheDay();
  }

  @override
  void dispose() {
    _dailyRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _initializeData() async {
    _storageService = await LocalStorageService.getInstance();
    await _loadSavedData();
    _loadUnreadNotifications();
    
    // Load all data in parallel with timeout to prevent hanging
    await Future.wait([
      _fetchPrayerFocus().timeout(Duration(seconds: 10), onTimeout: () {}),
      _fetchCommunitySpotlight().timeout(Duration(seconds: 10), onTimeout: () {}),
      _fetchUpcomingEvents().timeout(Duration(seconds: 10), onTimeout: () {}),
      _fetchNewMembers().timeout(Duration(seconds: 10), onTimeout: () {}),
    ]);
    
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('userData') ?? '';
  }

  void _setupDailyRefresh() {
    // Disabled automatic refresh to prevent rate limiting
  }

  Future<void> _checkAndPerformDailyRefresh() async {
    final lastRefresh = _storageService.getData<String>('last_daily_refresh');
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    DateTime? lastRefreshDate;
    if (lastRefresh != null) {
      try {
        final lastRefreshDateTime = DateTime.parse(lastRefresh);
        lastRefreshDate = DateTime(
          lastRefreshDateTime.year,
          lastRefreshDateTime.month,
          lastRefreshDateTime.day,
        );
      } catch (e) {
        // Invalid date format, treat as no previous refresh
      }
    }

    // Perform daily refresh if it's a new day
    if (lastRefreshDate == null || today.isAfter(lastRefreshDate)) {
      await _performDailyRefresh();
      await _storageService.saveData(
        'last_daily_refresh',
        now.toIso8601String(),
      );
    }
  }

  Future<void> _performDailyRefresh() async {
    try {
      // Silently refresh all data from API and sync with local storage
      await Future.wait([
        _fetchPrayerFocus(),
        _fetchCommunitySpotlight(),
        _fetchUserProfile(),
        _fetchTrainingProgress(),
        _fetchUpcomingEvents(),
        _fetchNewMembers(),
      ]);

      // Reload notifications after data refresh
      await _loadUnreadNotifications();

      // Update UI if widget is still mounted
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      // Silent refresh failed, continue with cached data
    }
  }

  Future<void> _loadUnreadNotifications() async {
    try {
      // First load from local storage
      final localNotifications = await _storageService.getNotifications();

      // Get read notification IDs
      final readNotificationIds = await _storageService
          .getReadNotificationIds();

      // Filter only unread notifications
      final unreadNotifications = localNotifications
          .where((n) {
            return !readNotificationIds.contains(n['id'].toString());
          })
          .map(
            (n) => {
              'id': n['id'],
              'title': n['title'] ?? 'Notification',
              'message': n['message'] ?? '',
              'type': 'general',
              'isRead': false,
            },
          )
          .toList();

      setState(() {
        _unreadNotifications = unreadNotifications.take(3).toList();
      });

      // Silently fetch new notifications from API
      await _fetchNotificationsSilently();
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _fetchNotificationsSilently() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey') ?? '';
      
      final uri = Uri.parse('${ApiService.baseUrl}/user').replace(
        queryParameters: {
          'endpoint': 'selectentry',
          'table': 'notification',
        },
      );
      final response = await http.get(
        uri,
        headers: {
          "Authorization": apiKey,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success' && data['data'] != null) {
          final apiNotifications = (data['data'] as List)
              .map(
                (item) => {
                  'id': item['id'],
                  'sender': item['sender'] ?? 0,
                  'receiver': item['receiver'] ?? 0,
                  'type': item['type'] ?? 0,
                  'message': item['message'] ?? '',
                  'created': item['created'] ?? '',
                  'status': item['status'] ?? 0,
                  'title': item['title'],
                },
              )
              .toList();

          // Save to local storage
          await _storageService.saveNotifications(apiNotifications);

          // Get read notification IDs and filter unread
          final readNotificationIds = await _storageService
              .getReadNotificationIds();
          final unreadNotifications = apiNotifications
              .where((n) {
                return !readNotificationIds.contains(n['id'].toString());
              })
              .map(
                (n) => {
                  'id': n['id'],
                  'title': n['title'] ?? 'Notification',
                  'message': n['message'] ?? '',
                  'type': 'general',
                  'isRead': false,
                },
              )
              .toList();

          setState(() {
            _unreadNotifications = unreadNotifications.take(3).toList();
          });
        }
      }
    } catch (e) {
      // Silent failure - keep existing notifications
    }
  }

  Future<void> _loadSavedData() async {
    // Load user preferences from SharedPreferences with user-specific keys
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail') ?? '';

    setState(() {
      _userName =
          prefs.getString('${userEmail}_name') ??
          prefs.getString('userName') ??
          "User";
    });

    // Load favorite verses
    final favorites = _storageService.getData<List<dynamic>>('favorite_verses');
    if (favorites != null) {
      _favoriteVerses = favorites.cast<String>().toSet();
    }

    // Load saved indices for current content
    _currentVerseIndex =
        _storageService.getData<int>('current_verse_index') ?? 0;
    _currentPrayerIndex =
        _storageService.getData<int>('current_prayer_index') ?? 0;
    _currentSpotlightIndex =
        _storageService.getData<int>('current_spotlight_index') ?? 0;

    // Load cached data
    final cachedVerses = _storageService.getVerses();
    if (cachedVerses.isNotEmpty) {
      _allVerses = cachedVerses;
      if (_currentVerseIndex < _allVerses.length) {
        _todayVerse = _allVerses[_currentVerseIndex];
      }
    }

    final cachedFocuses = _storageService.getFocuses();
    if (cachedFocuses.isNotEmpty) {
      _allPrayerFocus = cachedFocuses;
      if (_currentPrayerIndex < _allPrayerFocus.length) {
        _prayerFocus = _allPrayerFocus[_currentPrayerIndex];
      }
    }

    // Load cached community spotlight
    final cachedSpotlight = prefs.getString('community_spotlight_data');
    if (cachedSpotlight != null) {
      try {
        final data = jsonDecode(cachedSpotlight);
        final List<dynamic> spotlightData = data['data'] ?? [];
        if (spotlightData.isNotEmpty) {
          _allCommunitySpotlight = spotlightData
              .map(
                (spotlight) => {
                  'name': spotlight['name']?.toString() ?? '',
                  'title': spotlight['title']?.toString() ?? '',
                  'testimonies': spotlight['testimonies']?.toString() ?? '',
                },
              )
              .toList();
          if (_currentSpotlightIndex < _allCommunitySpotlight.length) {
            _communitySpotlight =
                _allCommunitySpotlight[_currentSpotlightIndex];
          }
        }
      } catch (e) {
       // print('Error loading cached community spotlight: $e');
      }
    }
  }

  Future<void> _saveCurrentState() async {
    await _storageService.saveData('current_verse_index', _currentVerseIndex);
    await _storageService.saveData('current_prayer_index', _currentPrayerIndex);
    await _storageService.saveData(
      'current_spotlight_index',
      _currentSpotlightIndex,
    );
    await _storageService.saveData('favorite_verses', _favoriteVerses.toList());
  }

  Future<void> _refreshData() async {
    await _loadSavedData();
    // Manual refresh only loads cached data to prevent rate limiting
  }

  Future<void> _fetchVerseOfTheDay() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      // 1) Try to load stored data from SharedPreferences first
      final cachedString = prefs.getString('verse_of_the_day');
      if (cachedString != null) {
        try {
          final Map<String, dynamic> cachedMap =
              Map<String, dynamic>.from(jsonDecode(cachedString));
          final List<dynamic> dataList = (cachedMap['data'] as List<dynamic>?) ?? [];

          if (dataList.isNotEmpty) {
            // Build _allVerses from cached data
            _allVerses = dataList
                .map(
                  (verse) => {
                    'verse': verse['content']?.toString() ?? '',
                    'reference': verse['bible_verse']?.toString() ?? '',
                    'exhortation': verse['exhortation']?.toString() ?? '',
                    'id': verse['id']?.toString() ??
                        DateTime.now().millisecondsSinceEpoch.toString(),
                  },
                )
                .toList();

            // Persist in local storage service (ensure consistency)
            await _storageService.saveVerses(_allVerses);

            // Restore indices/day info if available, otherwise compute sensible defaults
            final now = DateTime.now();
            final dayOfYear =
                cachedMap['day_of_year'] is int ? cachedMap['day_of_year'] as int : now.difference(DateTime(now.year, 1, 1)).inDays + 1;
            _verseDayNumber = dayOfYear;
            _verseDayTotal = _allVerses.length;

            _currentVerseIndex = (cachedMap['today_index'] is int)
                ? cachedMap['today_index'] as int
                : ((dayOfYear - 1) % _allVerses.length);

            if (_currentVerseIndex < 0 || _currentVerseIndex >= _allVerses.length) {
              _currentVerseIndex = 0;
            }

            if (mounted) {
              setState(() {
                _todayVerse = _allVerses[_currentVerseIndex];
                _updateVerseFavoriteStatus();
                _isLoadingVerse = false;
              });
            }
            return; // done - used cached SharedPreferences data
          }
        } catch (e) {
          // fallthrough to API fetch if cached parsing fails
        }
      }

      // 2) No usable cached data found -> call API with timeout
      final apiKey = prefs.getString('apikey') ?? '';
      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'dayverse',
        },
      );
      final resp = await http.get(
        uri,
        headers: {'Authorization': apiKey},
      ).timeout(Duration(seconds: 8));

      // Debug prints for diagnostics
      try {
        // ignore: avoid_print
        //print('dashboard: dayverse status=${resp.statusCode}');
        // ignore: avoid_print
       // print('dashboard: dayverse body=${resp.body}');
      } catch (_) {}

      final raw = jsonDecode(resp.body);
      Map<String, dynamic> normalized;
      if (raw is List) {
        normalized = {'status': 'success', 'data': raw};
      } else if (raw is Map<String, dynamic>) {
        normalized = Map<String, dynamic>.from(raw);
      } else {
        normalized = {'status': 'error'};
      }

      if (resp.statusCode == 200) {
        try {
          final dataList = (normalized['data'] as List<dynamic>?) ?? [];
          if (dataList.isNotEmpty) {
            final now = DateTime.now();
            final dayOfYear =
                now.difference(DateTime(now.year, 1, 1)).inDays + 1;

            // Find the item whose id matches the day of year when possible
            int found = -1;
            for (int i = 0; i < dataList.length; i++) {
              try {
                final item = dataList[i];
                final idVal = item['id'];
                final idInt =
                    int.tryParse(idVal?.toString() ?? '') ??
                    (idVal is int ? idVal : -1);
                if (idInt == dayOfYear) {
                  found = i;
                  break;
                }
              } catch (_) {}
            }

            final idx = found >= 0
                ? found
                : ((dayOfYear - 1) % dataList.length);
            normalized['today_index'] = idx;
            normalized['today_item'] = dataList[idx];
            normalized['today_id'] =
                (dataList[idx]['id']?.toString() ?? (idx + 1).toString());
            normalized['day_of_year'] = dayOfYear;

            // Build _allVerses for UI and cache
            _allVerses = dataList
                .map(
                  (verse) => {
                    'verse': verse['content']?.toString() ?? '',
                    'reference': verse['bible_verse']?.toString() ?? '',
                    'exhortation': verse['exhortation']?.toString() ?? '',
                    'id':
                        verse['id']?.toString() ??
                        DateTime.now().millisecondsSinceEpoch.toString(),
                  },
                )
                .toList();

            await _storageService.saveVerses(_allVerses);
            await prefs.setString('verse_of_the_day', jsonEncode(normalized));

            _verseDayNumber = dayOfYear;
            _verseDayTotal = _allVerses.length;

            _currentVerseIndex = idx;
            if (mounted) {
              setState(() {
                _todayVerse = _allVerses[_currentVerseIndex];
                _updateVerseFavoriteStatus();
                _isLoadingVerse = false;
              });
            }

            return;
          }
        } catch (_) {
          // Fall through to local fallback
        }
      }

      // 3) API returned no usable data or non-200 status, fallback to locally cached verses in storage service
      _allVerses = _storageService.getVerses();
      if (_allVerses.isNotEmpty && _currentVerseIndex < _allVerses.length) {
        if (mounted) {
          setState(() {
            _todayVerse = _allVerses[_currentVerseIndex];
            _updateVerseFavoriteStatus();
          });
        }
      }
    } catch (e) {
      // Network or other error: fallback to cached verses from storage service
      _allVerses = _storageService.getVerses();
      if (_allVerses.isNotEmpty && _currentVerseIndex < _allVerses.length) {
        if (mounted) {
          setState(() {
            _todayVerse = _allVerses[_currentVerseIndex];
            _updateVerseFavoriteStatus();
          });
        }
      }
    }
  }

  Future<void> _fetchPrayerFocus() async {
    try {
      final response = await ApiService.fetchPrayerFocus();
      if (response['status'] == 'success' && response['data'] != null) {
        final List<dynamic> prayerData = response['data'];
        if (prayerData.isNotEmpty) {
          _allPrayerFocus = prayerData
              .map(
                (prayer) => {
                  'id': prayer['id']?.toString() ?? '',
                  'title': prayer['title']?.toString() ?? '',
                  'subtitle': prayer['subtitle']?.toString() ?? '',
                  'description': prayer['description']?.toString() ?? '',
                },
              )
              .toList();

          await _storageService.saveFocuses(_allPrayerFocus);

          // Align prayer focus with day of year
          final now = DateTime.now();
          final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
          int foundIndex = _allPrayerFocus.indexWhere((focus) {
            final id = int.tryParse(focus['id'] ?? '');
            return id == dayOfYear;
          });

          if (foundIndex == -1) {
            foundIndex = (dayOfYear - 1) % _allPrayerFocus.length;
          }

          _currentPrayerIndex = foundIndex;

          setState(() {
            _prayerFocus = _allPrayerFocus[_currentPrayerIndex];
            _isLoadingPrayerFocus = false;
          });
        }
      }
    } catch (e) {
      _allPrayerFocus = _storageService.getFocuses();
      if (_allPrayerFocus.isNotEmpty &&
          _currentPrayerIndex < _allPrayerFocus.length) {
        setState(() {
          _prayerFocus = _allPrayerFocus[_currentPrayerIndex];
          _isLoadingPrayerFocus = false;
        });
      } else {
        setState(() {
          _isLoadingPrayerFocus = false;
        });
      }
    }
  }

  Future<void> _fetchCommunitySpotlight() async {
    // Always stop loading immediately
    if (mounted) {
      setState(() {
        _isLoadingSpotlight = false;
      });
    }
    
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedSpotlight = prefs.getString('community_spotlight_data');

      if (cachedSpotlight != null) {
        final data = jsonDecode(cachedSpotlight);
        final List<dynamic> spotlightData = data['data'] ?? [];
        if (spotlightData.isNotEmpty) {
          _allCommunitySpotlight = spotlightData
              .map(
                (spotlight) => {
                  'name': spotlight['name']?.toString() ?? '',
                  'title': spotlight['title']?.toString() ?? '',
                  'testimonies': spotlight['testimonies']?.toString() ?? '',
                },
              )
              .toList();
          if (_allCommunitySpotlight.isNotEmpty) {
            _currentSpotlightIndex = 0;
            if (mounted) {
              setState(() {
                _communitySpotlight = _allCommunitySpotlight[_currentSpotlightIndex];
              });
            }
          }
        }
      }

      // Skip API call to prevent hanging
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _fetchCommunitySpotlightSilently() async {
    try {
      //print('=== COMMUNITY SPOTLIGHT API DEBUG ===');
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');
      //print('API Key exists: ${apiKey != null}');

      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'selectentry',
          'table': 'community_spotlight',
        },
      );
      //print('Community Spotlight API Request URI: $uri');
      //print('Community Spotlight API Request Headers: {Authorization: $apiKey}');
      
      final response = await http.get(
        uri,
        headers: {
          'Authorization': apiKey ?? '',
        },
      );

      //print('Community Spotlight API Response Status: ${response.statusCode}');
      //print('Community Spotlight API Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success' && data['data'] != null) {
          // Save to cache
          await prefs.setString('community_spotlight_data', jsonEncode(data));

          final List<dynamic> spotlightData = data['data'];
          if (spotlightData.isNotEmpty) {
            _allCommunitySpotlight = spotlightData
                .map(
                  (spotlight) => {
                    'name': spotlight['name']?.toString() ?? '',
                    'title': spotlight['title']?.toString() ?? '',
                    'testimonies': spotlight['testimonies']?.toString() ?? '',
                  },
                )
                .toList();

            if (mounted && _allCommunitySpotlight.isNotEmpty) {
              setState(() {
                if (_currentSpotlightIndex < _allCommunitySpotlight.length) {
                  _communitySpotlight =
                      _allCommunitySpotlight[_currentSpotlightIndex];
                }
              });
            }
          }
        }
      }
    } catch (e) {
      // Silent failure - keep existing data
    }
  }

  Future<void> _fetchUserProfile() async {
    // Only use local storage to prevent wrong user data
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail') ?? '';

    setState(() {
      _userName =
          prefs.getString('${userEmail}_name') ??
          prefs.getString('userName') ??
          "User";
    });
  }

  Future<void> _fetchTrainingProgress() async {
    try {
      final response = await ApiService.fetchTrainingProgress();
      if (response['status'] == 'success') {
        final List<dynamic> progressData = response['data'] ?? [];
        double calculatedProgress = 0.0;

        if (progressData.isNotEmpty) {
          int completedCount = progressData
              .where(
                (item) => item['completed'] == true || item['completed'] == 1,
              )
              .length;
          calculatedProgress = progressData.isNotEmpty
              ? completedCount / progressData.length
              : 0.0;
        }

        await _storageService.saveData('training_progress', {
          'progress': calculatedProgress,
          'data': progressData,
          'lastUpdated': DateTime.now().toIso8601String(),
        });

        setState(() {
          _trainingProgress = calculatedProgress;
          _isLoadingProgress = false;
        });
      } else {
        await _loadCachedTrainingProgress();
      }
    } catch (e) {
      await _loadCachedTrainingProgress();
    }
  }

  Future<void> _fetchUpcomingEvents() async {
    try {
      // First try to get from local storage
      final eventsData = _storageService.getEvents();
      final now = DateTime.now();

      final upcomingEvents = eventsData
          .where((event) {
            try {
              final startTime = DateTime.parse(event['startTime']);
              return startTime.isAfter(now);
            } catch (e) {
              return false;
            }
          })
          .take(2)
          .map(
            (event) => {
              'title': event['title'] ?? 'Event',
              'description': event['description'] ?? '',
              'subtitle': event['subtitle'] ?? '',
              'time': event['startTime'] ?? '',
              'location': event['location'] ?? 'TBA',
            },
          )
          .toList();

      setState(() {
        _upcomingEvents = upcomingEvents;
        _isLoadingEvents = false;
      });

      // Silently fetch from events API to update local storage
      try {
        final prefs = await SharedPreferences.getInstance();
        final apiKey = prefs.getString('apikey');

        final uri = Uri.parse('https://v1.paamintl.org/user').replace(
          queryParameters: {
            'endpoint': 'selectentry',
            'table': 'events',
          },
        );
        final response = await http.get(
          uri,
          headers: {
            'Authorization': apiKey ?? '',
          },
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['status'] == 'success' && data['data'] != null) {
            final apiEvents = (data['data'] as List)
                .map(
                  (event) => {
                    'title': event['title'] ?? 'Event',
                    'description': event['description'] ?? '',
                    'subtitle': event['subtitle'] ?? '',
                    'startTime':
                        event['event_date'] ?? DateTime.now().toIso8601String(),
                    'endTime':
                        event['event_date'] ??
                        DateTime.now()
                            .add(Duration(hours: 2))
                            .toIso8601String(),
                    'location': event['location'] ?? 'TBA',
                    'type': 'event',
                    'registeredCount': 0,
                    'maxCapacity': 100,
                  },
                )
                .toList();

            await _storageService.saveEvents(apiEvents);

            // Update UI with new events
            final newUpcomingEvents = apiEvents
                .where((event) {
                  try {
                    final startTime = DateTime.parse(event['startTime']);
                    return startTime.isAfter(now);
                  } catch (e) {
                    return false;
                  }
                })
                .take(2)
                .map(
                  (event) => {
                    'title': event['title'] ?? 'Event',
                    'description': event['description'] ?? '',
                    'subtitle': event['subtitle'] ?? '',
                    'time': event['startTime'] ?? '',
                    'location': event['location'] ?? 'TBA',
                  },
                )
                .toList();

            if (mounted) {
              setState(() {
                _upcomingEvents = newUpcomingEvents;
              });
            }
          }
        }
      } catch (e) {
        // API call failed, but we already have local data
      }
    } catch (e) {
      setState(() {
        _isLoadingEvents = false;
      });
    }
  }

  Future<void> _fetchNewMembers() async {
    try {
      // First load from local storage
      final prefs = await SharedPreferences.getInstance();
      final cachedMembers = prefs.getString('members_data');

      if (cachedMembers != null) {
        final data = jsonDecode(cachedMembers);
        final List<dynamic> usersData = data['data'] ?? [];
        final members = usersData
            .take(6)
            .map(
              (user) => {
                'id': user['id'],
                'name': '${user['firstname'] ?? ''} ${user['lastname'] ?? ''}'
                    .trim(),
                'initials':
                    '${(user['firstname'] ?? '').isNotEmpty ? user['firstname'][0] : ''}${(user['lastname'] ?? '').isNotEmpty ? user['lastname'][0] : ''}',
                'country': user['country']?.toString() ?? '',
                'city': user['city']?.toString() ?? '',
              },
            )
            .toList();

        if (mounted) {
          setState(() {
            _newMembers = members;
            _isLoadingMembers = false;
          });
        }
      }

      // Silently fetch from API to update cache
      _fetchMembersSilently();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingMembers = false;
        });
      }
    }
  }

  Future<void> _fetchMembersSilently() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');

      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'listnewmembers',
          'table': 'users',
        },
      );
      final response = await http.get(
        uri,
        headers: {
          'Authorization': apiKey ?? '',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success' && data['data'] != null) {
          // Save to cache
          await prefs.setString('members_data', jsonEncode(data));

          final List<dynamic> usersData = data['data'];
          final members = usersData
              .take(20)
              .map(
                (user) => {
                  'id': user['id'],
                  'name': '${user['firstname'] ?? ''} ${user['lastname'] ?? ''}'
                      .trim(),
                  'initials':
                      '${(user['firstname'] ?? '').isNotEmpty ? user['firstname'][0] : ''}${(user['lastname'] ?? '').isNotEmpty ? user['lastname'][0] : ''}',
                  'country': user['country']?.toString() ?? '',
                  'city': user['city']?.toString() ?? '',
                },
              )
              .toList();

          if (mounted) {
            setState(() {
              _newMembers = members;
            });
          }
        }
      }
    } catch (e) {
      // Silent failure - keep existing data
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          // Main Content
          RefreshIndicator(
            onRefresh: _refreshData,
            color: primaryColor,
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 80),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _userName,
                                style: TextStyle(
                                  fontSize: 22,
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => NotificationsScreen(),
                                ),
                              );
                            },
                            child: Stack(
                              children: [
                                const Icon(
                                  Icons.notifications_none,
                                  size: 28,
                                  color: Colors.grey,
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: Container(
                                    height: 10,
                                    width: 10,
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(50),
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Hero Card
                    Container(
                      margin: const EdgeInsets.all(16),
                      height: 240,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        image: const DecorationImage(
                          image: AssetImage("assets/slide1.png"),
                          fit: BoxFit.cover,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  Colors.black.withOpacity(0.7),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 16,
                            left: 16,
                            right: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    "Devotional",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                const Text(
                                  "Daily Devotional for Victorious Living",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  "Discover how daily prayer can bring peace and strength into your life.",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.white70,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            DevotionalScreen(),
                                      ),
                                    );
                                  },
                                  child: const Text(
                                    "Read Now",
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

             /*       // Training Dashboard
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Your Training Progress",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _isLoadingProgress
                              ? SizedBox(
                                  height: 50,
                                  child: Center(
                                    child: LinearProgressIndicator(
                                      backgroundColor: Colors.grey[300],
                                      color: primaryColor,
                                    ),
                                  ),
                                )
                              : progressItem(
                                  "Overall Training Progress",
                                  _trainingProgress,
                                ),
                          const SizedBox(height: 12),
                          OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => TrainingPage(),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.all(14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: BorderSide(color: primaryColor),
                            ),
                            child: Text(
                              "Start Mandate Training Program",
                              style: TextStyle(color: primaryColor),
                            ),
                          ),
                        ],
                      ),
                    ),
*/
                    // Quick Actions
                    sectionTitle("Quick Actions"),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 3,
                      children: [
                        quickAction(
                          context,
                          Icons.book,
                          "Training",
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => TrainingPage(),
                            ),
                          ),
                        ),
                        quickAction(
                          context,
                          Icons.live_tv,
                          "Live Stream",
                          () => _showComingSoonModal(
                            'Live Stream',
                            'Watch live streams and recorded sessions',
                          ),
                        ),
                        quickAction(
                          context,
                          Icons.library_books,
                          "Library",
                          () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => LibraryScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Guidance Section
                    sectionTitle("Spiritual Guidance"),
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: const [
                              Text(
                                "Have Questions?",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              Text(
                                "Get AI-powered answers \nabout faith.",
                                style: TextStyle(color: Colors.white70),
                              ),
                            ],
                          ),
                          OutlinedButton(
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => AIGuidanceScreen(),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white30),
                              backgroundColor: Colors.white.withOpacity(0.2),
                            ),
                            child: const Text(
                              "Ask Now",
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Upcoming Events
                    sectionTitle("Upcoming Events"),
                    _isLoadingEvents
                        ? Container(
                            margin: const EdgeInsets.symmetric(horizontal: 16),
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: CircularProgressIndicator(color: primaryColor),
                            ),
                          )
                        : _upcomingEvents.isEmpty
                            ? Container(
                                margin: const EdgeInsets.symmetric(horizontal: 16),
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Text(
                                    'No upcoming events available',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ),
                              )
                        : Container(
                            margin: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              children: _upcomingEvents.map((event) {
                                final meetingTime = DateTime.parse(
                                  event['time'],
                                );
                                final day = meetingTime.day.toString();
                                final month = [
                                  'JAN',
                                  'FEB',
                                  'MAR',
                                  'APR',
                                  'MAY',
                                  'JUN',
                                  'JUL',
                                  'AUG',
                                  'SEP',
                                  'OCT',
                                  'NOV',
                                  'DEC',
                                ][meetingTime.month - 1];
                                final time = _formatTimeToAMPM(
                                  '${meetingTime.hour.toString().padLeft(2, '0')}:${meetingTime.minute.toString().padLeft(2, '0')}',
                                );

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: GestureDetector(
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) =>
                                              EventDetailsScreen(
                                                event: {
                                                  'title': event['title'],
                                                  'description':
                                                      event['description'],
                                                  'subtitle': event['subtitle'],
                                                  'startTime': event['time'],
                                                  'endTime': event['time'],
                                                  'type': event['type'],
                                                  'location': event['location'],
                                                },
                                              ),
                                        ),
                                      );
                                    },
                                    child: _buildEventCard(
                                      day,
                                      month,
                                      event['title'],
                                      time,
                                      primaryColor,
                                      subtitle: event['subtitle'],
                                      location: event['location'],
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),

                    // Members
                    sectionTitle("New Members"),
                    _isLoadingMembers
                        ? Container(
                            height: 140,
                            margin: const EdgeInsets.symmetric(horizontal: 16),
                            child: Center(
                              child: CircularProgressIndicator(color: primaryColor),
                            ),
                          )
                        : _newMembers.isEmpty
                            ? Container(
                                height: 140,
                                margin: const EdgeInsets.symmetric(horizontal: 16),
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Text(
                                    'No members available',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ),
                              )
                        : Container(
                            height: 140,
                            margin: const EdgeInsets.only(left: 16),
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: _newMembers.map((member) {
                                return _buildMemberCard(
                                  member['name'],
                                  member['initials'],
                                  () {},
                                  country: member['country'] ?? '',
                                  city: member['city'] ?? '',
                                );
                              }).toList(),
                            ),
                          ),

                    // Prayer Focus
                    sectionTitle("Today's Prayer Focus"),
                    _isLoadingPrayerFocus
                        ? Container(
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: CircularProgressIndicator(color: primaryColor),
                            ),
                          )
                        : _prayerFocus == null
                            ? Container(
                                margin: const EdgeInsets.all(16),
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Text(
                                    'No prayer focus available',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ),
                              )
                            : GestureDetector(
                      onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                        builder: (context) => FocusOfTheDayScreen(
                          prayerFocusData: _allPrayerFocus,
                          currentIndex: _currentPrayerIndex,
                        ),
                        ),
                      );
                      },
                      onPanUpdate: (details) async {
                      if (_allPrayerFocus.isEmpty) return;

                      if (details.delta.dx < -10 &&
                        _currentPrayerIndex < _allPrayerFocus.length - 1) {
                        setState(() {
                        _currentPrayerIndex++;
                        _prayerFocus = _allPrayerFocus[_currentPrayerIndex];
                        });
                        await _saveCurrentState();
                      } else if (details.delta.dx > 10 &&
                        _currentPrayerIndex > 0) {
                        setState(() {
                        _currentPrayerIndex--;
                        _prayerFocus = _allPrayerFocus[_currentPrayerIndex];
                        });
                        await _saveCurrentState();
                      }
                      },
                      child: Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                        colors: [primaryColor, Colors.black],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                        child: Column(
                          children: [
                            ListTile(
                              title: Text(
                                _prayerFocus?['title'] ?? 'Prayer Focus',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                _prayerFocus?['subtitle'] ?? '',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                            Divider(color: Colors.white30),
                            if (_prayerFocus?['description']?.isNotEmpty ==
                                true)
                              Text(
                                _prayerFocus!['description'],
                                style: TextStyle(
                                  fontStyle: FontStyle.italic,
                                  color: Colors.white70,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

 // Verse of the Day
                    sectionTitle("Verse of the Day"),
                    _isLoadingVerse
                        ? Container(
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: CircularProgressIndicator(color: primaryColor),
                            ),
                          )
                        : _todayVerse == null
                            ? Container(
                                margin: const EdgeInsets.all(16),
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Text(
                                    'No verse available',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ),
                              )
                            : GestureDetector(
                      onPanUpdate: (details) async {
                        if (_allVerses.isEmpty) return;

                        if (details.delta.dx < -10 &&
                            _currentVerseIndex < _allVerses.length - 1) {
                          setState(() {
                            _currentVerseIndex++;
                            _todayVerse = _allVerses[_currentVerseIndex];
                            _updateVerseFavoriteStatus();
                          });
                          await _saveCurrentState();
                        } else if (details.delta.dx > 10 &&
                            _currentVerseIndex > 0) {
                          setState(() {
                            _currentVerseIndex--;
                            _todayVerse = _allVerses[_currentVerseIndex];
                            _updateVerseFavoriteStatus();
                          });
                          await _saveCurrentState();
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border(
                            left: BorderSide(color: primaryColor, width: 4),
                          ),
                          boxShadow: [
                            BoxShadow(color: Colors.black12, blurRadius: 8),
                          ],
                        ),
                        child: Column(
                          children: [
                            if (_verseDayTotal > 0)
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  "Today: $_verseDayNumber/365",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ),
                            if (_todayVerse != null &&
                                _todayVerse!['verse']?.isNotEmpty == true) ...[
                              Text(
                                '"${_todayVerse!['verse']}"',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontStyle: FontStyle.italic,
                                  color: Colors.grey[700],
                                  height: 1.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                '- ${_todayVerse!['reference']}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ] else ...[
                              Center(
                                child: Text(
                                  'No verse available',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[500],
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.only(top: 16),
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(color: Colors.grey[300]!),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () async {
                                          final verseId =
                                              _todayVerse?['id'] ??
                                              'default_verse';
                                          setState(() {
                                            _isVerseFavorited =
                                                !_isVerseFavorited;
                                            if (_isVerseFavorited) {
                                              _favoriteVerses.add(verseId);
                                            } else {
                                              _favoriteVerses.remove(verseId);
                                            }
                                          });
                                          await _saveCurrentState();
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                _isVerseFavorited
                                                    ? 'Added to favorites'
                                                    : 'Removed from favorites',
                                              ),
                                              duration: Duration(seconds: 1),
                                            ),
                                          );
                                        },
                                        child: Icon(
                                          _isVerseFavorited
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: _isVerseFavorited
                                              ? Colors.red
                                              : Colors.grey[500],
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      if (_todayVerse != null &&
                                          _todayVerse!['verse']?.isNotEmpty ==
                                              true) ...[
                                        GestureDetector(
                                          onTap: () {
                                            final verseText =
                                                '"${_todayVerse!['verse']}" - ${_todayVerse!['reference']}';
                                            Share.share(
                                              '$verseText\n\nShared from PAAM Digital Hub',
                                              subject: 'Verse of the Day',
                                            );
                                          },
                                          child: Icon(
                                            Icons.share,
                                            color: Colors.grey[500],
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        GestureDetector(
                                          onTap: () {
                                            final verseText =
                                                '"${_todayVerse!['verse']}" - ${_todayVerse!['reference']}';
                                            Clipboard.setData(
                                              ClipboardData(text: verseText),
                                            );
                                            ScaffoldMessenger.of(
                                              context,
                                            ).showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Verse copied to clipboard',
                                                ),
                                                duration: Duration(seconds: 1),
                                              ),
                                            );
                                          },
                                          child: Icon(
                                            Icons.copy,
                                            color: Colors.grey[500],
                                            size: 20,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  if (_todayVerse != null &&
                                      _todayVerse!['exhortation']?.isNotEmpty ==
                                          true)
                                    GestureDetector(
                                      onTap: () {
                                        _showVerseExhortation();
                                      },
                                      child: Text(
                                        "Read More",
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: primaryColor,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Community Spotlight
                    sectionTitle("Community Spotlight"),
                    _isLoadingSpotlight
                        ? Container(
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.all(20),
                            child: Center(
                              child: CircularProgressIndicator(color: primaryColor),
                            ),
                          )
                        : _communitySpotlight == null
                            ? Container(
                                margin: const EdgeInsets.all(16),
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Center(
                                  child: Text(
                                    'No community spotlight available',
                                    style: TextStyle(color: Colors.grey[600]),
                                  ),
                                ),
                              )
                            : GestureDetector(
                      onPanUpdate: (details) {
                        if (_allCommunitySpotlight.isEmpty) return;

                        if (details.delta.dx < -10 &&
                            _currentSpotlightIndex <
                                _allCommunitySpotlight.length - 1) {
                          setState(() {
                            _currentSpotlightIndex++; // Swipe left = go to previous (older)
                            _communitySpotlight =
                                _allCommunitySpotlight[_currentSpotlightIndex];
                          });
                        } else if (details.delta.dx > 10 &&
                            _currentSpotlightIndex > 0) {
                          setState(() {
                            _currentSpotlightIndex--; // Swipe right = go to recent (newer)
                            _communitySpotlight =
                                _allCommunitySpotlight[_currentSpotlightIndex];
                          });
                        }
                      },
                      child: Container(
                        margin: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: primaryColor, width: 1),
                          boxShadow: [
                            BoxShadow(color: Colors.black12, blurRadius: 8),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              height: 160,
                              decoration: BoxDecoration(
                                color: primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.vertical(
                                  top: Radius.circular(16),
                                ),
                              ),
                              child: Center(
                                child: Icon(
                                  Icons.person,
                                  size: 80,
                                  color: primaryColor.withOpacity(0.5),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                children: [
                                  if (_communitySpotlight != null &&
                                      _communitySpotlight!['testimonies']
                                              ?.isNotEmpty ==
                                          true) ...[
                                    Text(
                                      '"${_communitySpotlight!['testimonies']}"',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontStyle: FontStyle.italic,
                                        color: Colors.grey[700],
                                        height: 1.5,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 16),
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            '- ${_communitySpotlight!['name']}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: primaryColor,
                                            ),
                                          ),
                                          Text(
                                            _communitySpotlight!['title'] ?? '',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[500],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ] else ...[
                                    Center(
                                      child: Text(
                                        'No community spotlight available',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.grey[500],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                   
                  ],
                ),
              ),
            ),
          ),

          // Overlay Notifications
          if (_unreadNotifications.isNotEmpty)
            Positioned(
              top: 50,
              left: 8,
              right: 8,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Notifications',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _unreadNotifications.clear();
                              });
                            },
                            child: Icon(
                              Icons.close,
                              size: 20,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ..._unreadNotifications.take(3).map((notification) {
                      return Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: Colors.grey[300]!,
                            width: 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ListTile(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          leading: Container(
                            padding: EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: primaryColor.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              _getNotificationIcon(notification['type']),
                              color: primaryColor,
                              size: 16,
                            ),
                          ),
                          title: Text(
                            notification['title'],
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Text(
                            notification['message'],
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Icon(
                            Icons.arrow_forward_ios,
                            size: 14,
                            color: Colors.grey[400],
                          ),
                          onTap: () => _handleNotificationTap(notification),
                        ),
                      );
                    }),
                    SizedBox(height: 8),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget progressItem(String title, double progress) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            Text(
              "${(progress * 100).toInt()}%",
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: Colors.grey[300],
            color: primaryColor,
          ),
        ),
      ],
    );
  }

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black,
        ),
      ),
    );
  }

  Widget quickAction(
    BuildContext context,
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primaryColor, width: 1),
          boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              backgroundColor: primaryColor.withOpacity(0.1),
              child: Icon(icon, color: primaryColor),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventCard(
    String day,
    String month,
    String title,
    String time,
    Color color, {
    String? subtitle,
    String? location,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: primaryColor, width: 1),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  day,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  month,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                if (subtitle?.isNotEmpty == true) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: Colors.grey[500]),
                    const SizedBox(width: 4),
                    Text(
                      time,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    if (location?.isNotEmpty == true) ...[
                      const SizedBox(width: 12),
                      Icon(
                        Icons.location_on,
                        size: 14,
                        color: Colors.grey[500],
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          location!,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showVerseExhortation() {
    if (_todayVerse == null) return;
    final verse = _todayVerse!;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          verse['reference'],
          style: TextStyle(fontWeight: FontWeight.bold, color: primaryColor),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '"${verse['verse']}"',
              style: TextStyle(
                fontSize: 16,
                fontStyle: FontStyle.italic,
                color: Colors.grey[700],
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                verse['exhortation'] ?? '',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[800],
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: TextStyle(color: primaryColor)),
          ),
        ],
      ),
    );
  }

  // void _showWelcomeDialog(Map<String, dynamic> member) {
  //   final TextEditingController messageController = TextEditingController(
  //     text:
  //         "Welcome to PAAM, ${member['name']}! We're excited to have you as part of our community. 🙏",
  //   );

  //   showDialog(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       title: Text('Send Welcome Message'),
  //       content: Column(
  //         mainAxisSize: MainAxisSize.min,
  //         children: [
  //           Text('To: ${member['name']}'),
  //           const SizedBox(height: 16),
  //           TextField(
  //             controller: messageController,
  //             maxLines: 3,
  //             decoration: InputDecoration(
  //               labelText: 'Message',
  //               border: OutlineInputBorder(),
  //             ),
  //           ),
  //         ],
  //       ),
  //       actions: [
  //         TextButton(
  //           onPressed: () => Navigator.pop(context),
  //           child: Text('Cancel'),
  //         ),
  //         ElevatedButton(
  //           onPressed: () async {
  //             try {
  //               await ApiService.sendWelcomeMessage(
  //                 recipientId: member['id'],
  //                 message: messageController.text,
  //               );
  //               Navigator.pop(context);
  //               ScaffoldMessenger.of(context).showSnackBar(
  //                 SnackBar(
  //                   content: Text('Welcome message sent to ${member['name']}!'),
  //                   backgroundColor: primaryColor,
  //                 ),
  //               );
  //             } catch (e) {
  //               ScaffoldMessenger.of(context).showSnackBar(
  //                 SnackBar(
  //                   content: Text('Failed to send message'),
  //                   backgroundColor: Colors.red,
  //                 ),
  //               );
  //             }
  //           },
  //           style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
  //           child: Text('Send', style: TextStyle(color: Colors.white)),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Widget _buildMemberCard(
    String name,
    String initials,
    VoidCallback onTap, {
    String country = '',
    String city = '',
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primaryColor.withOpacity(0.1),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  initials,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: primaryColor,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: city.isEmpty && country.isEmpty
                  ? Text(
                      "Nigeria",
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (city.isNotEmpty)
                          Text(
                            city,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                        if (city.isNotEmpty && country.isNotEmpty)
                          Text(
                            ', ',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: primaryColor.withOpacity(0.8),
                            ),
                          ),
                        if (country.isNotEmpty)
                          Text(
                            country,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: primaryColor.withOpacity(0.8),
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

  void _updateVerseFavoriteStatus() {
    final verseId = _todayVerse?['id'] ?? 'default_verse';
    _isVerseFavorited = _favoriteVerses.contains(verseId);
  }

  Future<void> _loadCachedTrainingProgress() async {
    final cachedProgress = _storageService.getData<Map<String, dynamic>>(
      'training_progress',
    );
    setState(() {
      _trainingProgress = cachedProgress?['progress']?.toDouble() ?? 0.0;
      _isLoadingProgress = false;
    });
  }

  IconData _getNotificationIcon(String type) {
    switch (type) {
      case 'training':
        return Icons.school;
      case 'event':
        return Icons.event;
      case 'devotional':
        return Icons.book;
      case 'donation':
        return Icons.card_giftcard;
      default:
        return Icons.notifications;
    }
  }

  String _formatTimeToAMPM(String timeString) {
    try {
      final time = DateTime.parse('2024-01-01 $timeString:00');
      int hour = time.hour;
      int minute = time.minute;
      String period = hour >= 12 ? 'PM' : 'AM';

      if (hour > 12) {
        hour -= 12;
      } else if (hour == 0) {
        hour = 12;
      }

      return '$hour:${minute.toString().padLeft(2, '0')} $period';
    } catch (e) {
      return timeString;
    }
  }

  Future<void> _handleNotificationTap(Map<String, dynamic> notification) async {
    // Mark notification as read
    await _storageService.markNotificationAsRead(notification['id'].toString());

    // Reload unread notifications
    await _loadUnreadNotifications();

    // Navigate to notifications screen
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationsScreen()),
    );
  }

  Future<Map<String, String>> _getUserLocationData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userData = prefs.getString('userData');

      if (userData != null && userData.isNotEmpty) {
        final userMap = jsonDecode(userData);
        final country = userMap['country']?.toString() ?? '';
        final city = userMap['city']?.toString() ?? '';

        return {'city': city, 'country': country};
      }
      return {'city': '', 'country': ''};
    } catch (e) {
      return {'city': '', 'country': ''};
    }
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
}
