import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static LocalStorageService? _instance;
  static SharedPreferences? _preferences;

  static const String _versesKey = 'verses';
  static const String _focusesKey = 'focuses';
  static const String _eventsKey = 'events';
  static const String _booksKey = 'books';
  static const String _videosKey = 'videos';
  static const String _marketplaceItemsKey = 'marketplace_items';
  static const String _trainingProgramsKey = 'training_programs';
  static const String _trainingModulesKey = 'training_modules';
  static const String _trainingCoursesKey = 'training_courses';
  static const String _meetingsKey = 'meetings';
  static const String _userProfileKey = 'user_profile';

  LocalStorageService._();

  static Future<LocalStorageService> getInstance() async {
    _instance ??= LocalStorageService._();
    _preferences ??= await SharedPreferences.getInstance();
    return _instance!;
  }

  // Generic methods
  Future<void> saveData(String key, dynamic data) async {
    final jsonString = json.encode(data);
    await _preferences!.setString(key, jsonString);
  }

  T? getData<T>(String key) {
    final jsonString = _preferences!.getString(key);
    if (jsonString != null) {
      return json.decode(jsonString) as T;
    }
    return null;
  }

  Future<void> removeData(String key) async {
    await _preferences!.remove(key);
  }

  Future<void> clearAll() async {
    await _preferences!.clear();
  }

  // Verses
  Future<void> saveVerses(List<Map<String, dynamic>> verses) async {
    await saveData(_versesKey, verses);
  }

  List<Map<String, dynamic>> getVerses() {
    final data = getData<List<dynamic>>(_versesKey);
    return data?.cast<Map<String, dynamic>>() ?? _getDefaultVerses();
  }

  // Focus of the Day
  Future<void> saveFocuses(List<Map<String, dynamic>> focuses) async {
    await saveData(_focusesKey, focuses);
  }

  List<Map<String, dynamic>> getFocuses() {
    final data = getData<List<dynamic>>(_focusesKey);
    return data?.cast<Map<String, dynamic>>() ?? _getDefaultFocuses();
  }

  // Events
  Future<void> saveEvents(List<Map<String, dynamic>> events) async {
    await saveData(_eventsKey, events);
  }

  List<Map<String, dynamic>> getEvents() {
    final data = getData<List<dynamic>>(_eventsKey);
    return data?.cast<Map<String, dynamic>>() ?? _getDefaultEvents();
  }

  // Books
  Future<void> saveBooks(List<Map<String, dynamic>> books) async {
    await saveData(_booksKey, books);
  }

  List<Map<String, dynamic>> getBooks() {
    final data = getData<List<dynamic>>(_booksKey);
    return data?.cast<Map<String, dynamic>>() ?? _getDefaultBooks();
  }

  // Videos
  Future<void> saveVideos(List<Map<String, dynamic>> videos) async {
    await saveData(_videosKey, videos);
  }

  List<Map<String, dynamic>> getVideos() {
    final data = getData<List<dynamic>>(_videosKey);
    return data?.cast<Map<String, dynamic>>() ?? _getDefaultVideos();
  }

  // Marketplace Items
  Future<void> saveMarketplaceItems(List<Map<String, dynamic>> items) async {
    await saveData(_marketplaceItemsKey, items);
  }

  List<Map<String, dynamic>> getMarketplaceItems() {
    final data = getData<List<dynamic>>(_marketplaceItemsKey);
    return data?.cast<Map<String, dynamic>>() ?? _getDefaultMarketplaceItems();
  }

  // Training Programs
  Future<void> saveTrainingPrograms(List<Map<String, dynamic>> programs) async {
    await saveData(_trainingProgramsKey, programs);
  }

  List<Map<String, dynamic>> getTrainingPrograms() {
    final data = getData<List<dynamic>>(_trainingProgramsKey);
    return data?.cast<Map<String, dynamic>>() ?? [];
  }

  // Training Modules
  Future<void> saveTrainingModules(List<Map<String, dynamic>> modules) async {
    await saveData(_trainingModulesKey, modules);
  }

  List<Map<String, dynamic>> getTrainingModules() {
    final data = getData<List<dynamic>>(_trainingModulesKey);
    return data?.cast<Map<String, dynamic>>() ?? [];
  }

  // Training Courses
  Future<void> saveTrainingCourses(List<Map<String, dynamic>> courses) async {
    await saveData(_trainingCoursesKey, courses);
  }

  List<Map<String, dynamic>> getTrainingCourses() {
    final data = getData<List<dynamic>>(_trainingCoursesKey);
    return data?.cast<Map<String, dynamic>>() ?? [];
  }

  // Meetings
  Future<void> saveMeetings(List<Map<String, dynamic>> meetings) async {
    await saveData(_meetingsKey, meetings);
  }

  List<Map<String, dynamic>> getMeetings() {
    final data = getData<List<dynamic>>(_meetingsKey);
    return data?.cast<Map<String, dynamic>>() ?? _getDefaultMeetings();
  }

  // User Profile
  Future<void> saveUserProfile(Map<String, dynamic> profile) async {
    await saveData(_userProfileKey, profile);
  }

  Map<String, dynamic>? getUserProfile() {
    return getData<Map<String, dynamic>>(_userProfileKey);
  }

  // Donation History
  Future<List<Map<String, dynamic>>> getDonationHistory() async {
    final data = getData<List<dynamic>>('donation_history');
    return data?.cast<Map<String, dynamic>>() ?? [];
  }

  Future<void> saveDonation(Map<String, dynamic> donation) async {
    final currentHistory = await getDonationHistory();
    currentHistory.insert(0, donation);
    await saveData('donation_history', currentHistory);
  }

  // Notifications
  Future<List<Map<String, dynamic>>> getNotifications() async {
    final data = getData<List<dynamic>>('notifications');
    return data?.cast<Map<String, dynamic>>() ?? _getDefaultNotifications();
  }

  Future<void> saveNotifications(List<Map<String, dynamic>> notifications) async {
    await saveData('notifications', notifications);
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    // Add to read notifications list
    final readIds = await getReadNotificationIds();
    if (!readIds.contains(notificationId)) {
      readIds.add(notificationId);
      await saveData('read_notification_ids', readIds);
    }
  }

  Future<List<String>> getReadNotificationIds() async {
    final data = getData<List<dynamic>>('read_notification_ids');
    return data?.cast<String>() ?? [];
  }

  List<Map<String, dynamic>> _getDefaultNotifications() {
    return [
      {
        'id': 'notif_1',
        'title': 'New Training Module Available',
        'message': 'Leadership Foundations module is now available for enrollment',
        'type': 'training',
        'isRead': false,
        'timestamp': DateTime.now().subtract(Duration(hours: 2)).toIso8601String(),
        'navigationRoute': '/training',
      },
      {
        'id': 'notif_2',
        'title': 'Upcoming Prayer Meeting',
        'message': 'Join us tomorrow at 7 PM for our weekly prayer session',
        'type': 'event',
        'isRead': false,
        'timestamp': DateTime.now().subtract(Duration(hours: 5)).toIso8601String(),
        'navigationRoute': '/meetings',
      },
      {
        'id': 'notif_3',
        'title': 'New Devotional Available',
        'message': 'Today\'s devotional "Walking in Faith" is ready for you',
        'type': 'devotional',
        'isRead': false,
        'timestamp': DateTime.now().subtract(Duration(hours: 8)).toIso8601String(),
        'navigationRoute': '/devotional',
      },
    ];
  }

  // User Settings
  Future<void> saveUserSettings(Map<String, dynamic> settings) async {
    await saveData('user_settings', settings);
  }

  Map<String, dynamic> getUserSettings() {
    return getData<Map<String, dynamic>>('user_settings') ?? {};
  }

  // App State
  Future<void> saveAppState(Map<String, dynamic> state) async {
    await saveData('app_state', state);
  }

  Map<String, dynamic> getAppState() {
    return getData<Map<String, dynamic>>('app_state') ?? {};
  }

  // Favorites Management
  Future<void> saveFavorites(String type, List<String> favorites) async {
    await saveData('favorites_$type', favorites);
  }

  List<String> getFavorites(String type) {
    final data = getData<List<dynamic>>('favorites_$type');
    return data?.cast<String>() ?? [];
  }

  // Cache Management
  Future<void> clearCache() async {
    final keys = ['verses', 'focuses', 'events', 'training_progress', 'app_state'];
    for (String key in keys) {
      await removeData(key);
    }
  }

  // Initialize with default data
  Future<void> initializeDefaultData() async {
//if (getVerses().isEmpty) await saveVerses(_getDefaultVerses());
   // if (getFocuses().isEmpty) await saveFocuses(_getDefaultFocuses());
  //  if (getEvents().isEmpty) await saveEvents(_getDefaultEvents());
   // if (getBooks().isEmpty) await saveBooks(_getDefaultBooks());
  //  if (getVideos().isEmpty) await saveVideos(_getDefaultVideos());
    if (getMarketplaceItems().isEmpty) await saveMarketplaceItems(_getDefaultMarketplaceItems());
    if (getMeetings().isEmpty) await saveMeetings(_getDefaultMeetings());
    final notifications = await getNotifications();
    if (notifications.isEmpty) await saveNotifications(_getDefaultNotifications());
  }

  // Default data methods
  List<Map<String, dynamic>> _getDefaultVerses() {
    return [];
  }

  List<Map<String, dynamic>> _getDefaultFocuses() {
    return [
      {
        'title': 'Gratitude in All Circumstances',
        'content': 'Today, let us focus on cultivating a heart of gratitude, even in challenging times. When we choose to be thankful, we shift our perspective from what we lack to the abundance of God\'s blessings in our lives.',
        'date': DateTime.now().subtract(Duration(days: 2)).toIso8601String(),
      },
      {
        'title': 'Walking in Faith',
        'content': 'Faith is not the absence of doubt, but the choice to trust God despite our uncertainties. Today, take one step forward in faith, knowing that God\'s grace is sufficient for every challenge you face.',
        'date': DateTime.now().subtract(Duration(days: 1)).toIso8601String(),
      },
      {
        'title': 'Love in Action',
        'content': 'Love is more than a feeling; it\'s a choice we make daily. Today, look for opportunities to show God\'s love through your words, actions, and presence with others.',
        'date': DateTime.now().toIso8601String(),
      },
    ];
  }

  List<Map<String, dynamic>> _getDefaultEvents() {
    return [
      {
        'title': 'Community Workshop',
        'description': 'Leadership training for community members',
        'startTime': DateTime(2024, 12, 15, 10, 0).toIso8601String(),
        'endTime': DateTime(2024, 12, 15, 12, 0).toIso8601String(),
        'location': 'Main Hall',
        'type': 'workshop',
        'registeredCount': 45,
        'maxCapacity': 100,
      },
      {
        'title': 'Youth Fellowship',
        'description': 'Monthly gathering for young adults',
        'startTime': DateTime(2024, 12, 22, 18, 0).toIso8601String(),
        'endTime': DateTime(2024, 12, 22, 20, 0).toIso8601String(),
        'location': 'Youth Center',
        'type': 'fellowship',
        'registeredCount': 28,
        'maxCapacity': 50,
      },
    ];
  }

  List<Map<String, dynamic>> _getDefaultBooks() {
    return [
      {
        'title': 'The Purpose Driven Life',
        'author': 'Rick Warren',
        'description': 'A spiritual journey to discover your purpose',
        'category': 'Spiritual Growth',
        'rating': 4.8,
        'price': 15.99,
        'imageUrl': 'assets/book1.jpg',
      },
      {
        'title': 'Jesus Calling',
        'author': 'Sarah Young',
        'description': 'Daily devotions for peace and comfort',
        'category': 'Devotional',
        'rating': 4.7,
        'price': 12.99,
        'imageUrl': 'assets/book2.jpg',
      },
    ];
  }

  List<Map<String, dynamic>> _getDefaultVideos() {
    return [
      {
        'title': 'The Power of Prayer',
        'description': 'Understanding the importance of prayer in daily life',
        'duration': '15:30',
        'category': 'Prayer',
        'thumbnailUrl': 'assets/video1.jpg',
        'videoUrl': 'assets/video1.mp4',
      },
      {
        'title': 'Walking in Faith',
        'description': 'How to strengthen your faith journey',
        'duration': '22:45',
        'category': 'Faith',
        'thumbnailUrl': 'assets/video2.jpg',
        'videoUrl': 'assets/video2.mp4',
      },
    ];
  }

  List<Map<String, dynamic>> _getDefaultMarketplaceItems() {
    return [
      {
        'title': 'Prayer Journal',
        'description': 'Beautiful leather-bound prayer journal',
        'price': 24.99,
        'category': 'Books & Journals',
        'imageUrl': 'assets/journal1.jpg',
        'rating': 4.9,
      },
      {
        'title': 'Worship Music Collection',
        'description': 'Inspiring worship songs for your spiritual journey',
        'price': 19.99,
        'category': 'Music',
        'imageUrl': 'assets/music1.jpg',
        'rating': 4.6,
      },
    ];
  }

  List<Map<String, dynamic>> _getDefaultMeetings() {
    return [
      {
        'title': 'Weekly Prayer Meeting',
        'description': 'Join us for our weekly prayer session',
        'startTime': DateTime.now().add(Duration(days: 1, hours: 19)).toIso8601String(),
        'duration': '1 hour',
        'type': 'prayer',
        'participants': 25,
      },
      {
        'title': 'Bible Study Group',
        'description': 'Deep dive into scripture study',
        'startTime': DateTime.now().add(Duration(days: 3, hours: 14)).toIso8601String(),
        'duration': '2 hours',
        'type': 'study',
        'participants': 15,
      },
    ];
  }
}