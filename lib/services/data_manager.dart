import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class DataManager {
  static DataManager? _instance;
  static DataManager get instance => _instance ??= DataManager._();
  DataManager._();

  static const Duration _refreshInterval = Duration(hours: 24);
  Timer? _refreshTimer;

  // Cache keys with timestamps
  static const Map<String, String> _cacheKeys = {
    'prayer_focus': 'prayer_focus_timestamp',
    'verse_of_the_day': 'verse_of_the_day_timestamp',
    'community_spotlight': 'community_spotlight_timestamp',
    'training_programs': 'training_programs_timestamp',
    'training_modules': 'training_modules_timestamp',
    'livestreams': 'livestreams_timestamp',
    'devotionals': 'devotionals_timestamp',
    'events': 'events_timestamp',
    'new_members': 'new_members_timestamp',
    'free_books': 'free_books_timestamp',
    'premium_books': 'premium_books_timestamp',
    'videos': 'videos_timestamp',
  };

  Future<void> initialize() async {
    // Add startup delay to prevent immediate API calls
    await Future.delayed(Duration(seconds: 5));
    await _scheduleAutoRefresh();
    await _checkAndRefreshExpiredData();
  }

  Future<void> _scheduleAutoRefresh() async {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(_refreshInterval, (timer) {
      _refreshAllData();
    });
  }

  Future<void> _checkAndRefreshExpiredData() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    
    for (final entry in _cacheKeys.entries) {
      final timestampKey = entry.value;
      final lastRefresh = prefs.getString(timestampKey);
      
      if (lastRefresh == null) {
        await _refreshDataType(entry.key);
        // Add delay between refreshes
        await Future.delayed(Duration(seconds: 15));
      } else {
        final lastRefreshTime = DateTime.parse(lastRefresh);
        if (now.difference(lastRefreshTime) >= _refreshInterval) {
          await _refreshDataType(entry.key);
          // Add delay between refreshes
          await Future.delayed(Duration(seconds: 15));
        }
      }
    }
  }

  Future<void> _refreshAllData() async {
    for (final dataType in _cacheKeys.keys) {
      await _refreshDataType(dataType);
      // Add delay between each data type refresh
      await Future.delayed(Duration(seconds: 15));
    }
  }

  Future<void> _refreshDataType(String dataType) async {
    try {
      Map<String, dynamic> response;
      
      switch (dataType) {
        case 'prayer_focus':
          response = await ApiService.fetchPrayerFocusRaw();
          break;
        case 'verse_of_the_day':
          response = await ApiService.fetchVerseOfTheDayRaw();
          break;
        case 'community_spotlight':
          response = await ApiService.fetchCommunitySpotlightRaw();
          break;
        case 'training_programs':
          response = await ApiService.fetchTrainingProgramsRaw();
          break;
        case 'training_modules':
          response = await ApiService.fetchTrainingModulesRaw();
          break;
        case 'livestreams':
          response = await ApiService.fetchLivestreamsRaw();
          break;
        case 'devotionals':
          response = await ApiService.fetchDevotionalsRaw();
          break;
        case 'events':
          response = await ApiService.fetchUpcomingEventsRaw();
          break;
        case 'new_members':
          response = await ApiService.fetchNewMembersRaw();
          break;
        case 'free_books':
          response = await ApiService.fetchFreeBooksRaw();
          break;
        case 'premium_books':
          response = await ApiService.fetchPremiumBooksRaw();
          break;
        case 'videos':
          response = await ApiService.fetchVideosRaw();
          break;
        default:
          return;
      }

      if (response['status'] == 'success') {
        await _saveToCache(dataType, response);
      }
    } catch (e) {
    }
  }

  Future<void> _saveToCache(String dataType, Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(dataType, jsonEncode(data));
    await prefs.setString(_cacheKeys[dataType]!, DateTime.now().toIso8601String());
  }

  Future<Map<String, dynamic>> getData(String dataType) async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString(dataType);
    
    if (cachedData != null) {
      return jsonDecode(cachedData);
    }
    
    // If no cached data, try to fetch once
    await _refreshDataType(dataType);
    final newCachedData = prefs.getString(dataType);
    
    if (newCachedData != null) {
      return jsonDecode(newCachedData);
    }
    
    return {'status': 'error', 'message': 'No data available'};
  }

  Future<void> manualRefresh(String dataType) async {
    await _refreshDataType(dataType);
  }

  Future<void> manualRefreshAll() async {
    await _refreshAllData();
  }

  void dispose() {
    _refreshTimer?.cancel();
  }
}