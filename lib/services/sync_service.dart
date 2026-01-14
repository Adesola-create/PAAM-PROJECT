import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  static bool _isInitialized = false;

  static void initialize() {
    if (!_isInitialized) {
      _instance._startConnectivityListener();
      _isInitialized = true;
    }
  }

  void _startConnectivityListener() {
    Connectivity().onConnectivityChanged.listen((List<ConnectivityResult> results) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        _syncPendingData();
      }
    });
  }

  Future<void> _syncPendingData() async {
    final prefs = await SharedPreferences.getInstance();
    
    // Check for pending profile updates
    final pendingProfile = prefs.getString('pending_profile_sync');
    if (pendingProfile != null) {
      await _syncProfile(jsonDecode(pendingProfile));
    }
    
    // Add other sync operations here as needed
  }

  Future<void> _syncProfile(Map<String, dynamic> profileData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userData = prefs.getString('userData') ?? '';
      final user = jsonDecode(userData);

      final uri = Uri.parse('https://v1.paamintl.org/user').replace(
        queryParameters: {
          'endpoint': 'updateentry',
          ...profileData.map((key, value) => MapEntry(key, value.toString())),
        },
      );

      final response = await http.get(
        uri,
        headers: {
          'Authorization': user['apikey'],
        },
      );

      if (response.statusCode == 200) {
        // Remove from pending sync
        await prefs.remove('pending_profile_sync');
      }
    } catch (e) {
      // Keep in pending if sync fails
    }
  }

  static Future<void> addPendingProfileSync(Map<String, dynamic> profileData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pending_profile_sync', jsonEncode(profileData));
  }
}