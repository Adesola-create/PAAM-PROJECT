import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'data_manager.dart';

class ApiService {
  static const String baseUrl = "https://v1.paamintl.org";

  // 🔑 Master API Key (required by server for all requests)

  // Global rate limiting
  static DateTime? _lastApiCall;
  static const Duration _globalRateLimit = Duration(seconds: 10);

  // Persistent local storage keys
  static const String _keyTrainingProgress = 'cached_training_progress';
  static const String _keyDevotionals = 'cached_devotionals';
  static const String _keyLivestreams = 'cached_livestreams';
  static const String _keyEvents = 'cached_events';
  static const String _keyNewMembers = 'cached_new_members';

  // Cache timestamps
  static const String _keyTrainingProgressTime =
      'cached_training_progress_time';
  static const String _keyDevotionalsTime = 'cached_devotionals_time';
  static const String _keyLivestreamsTime = 'cached_livestreams_time';
  static const String _keyEventsTime = 'cached_events_time';
  static const String _keyNewMembersTime = 'cached_new_members_time';

  static const Duration _cacheExpiry = Duration(hours: 1);

  // Save token to SharedPreferences
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString("auth_token", token);
  }

  // Get saved token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString("auth_token");
  }

  // Logout & clear token and user data
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // Clear all cached data
  }

  // Headers without token (for signup & login)
  static Map<String, String> _defaultHeaders() {
    return {
      "Content-Type": "application/json",
    //  "Authorization": apiKey, // ✅ Add API key for login/register
    };
  }

  // Check if cached data is still valid
  static Future<bool> _isCacheValid(String timeKey) async {
    final prefs = await SharedPreferences.getInstance();
    final cachedTime = prefs.getString(timeKey);
    if (cachedTime == null) return false;

    final cacheDateTime = DateTime.parse(cachedTime);
    return DateTime.now().difference(cacheDateTime) < _cacheExpiry;
  }

  // Save data to local storage
  static Future<void> _saveToCache(
    String dataKey,
    String timeKey,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(dataKey, jsonEncode(data));
    await prefs.setString(timeKey, DateTime.now().toIso8601String());
  }

  // Load data from local storage
  static Future<Map<String, dynamic>?> _loadFromCache(String dataKey) async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString(dataKey);
    return cachedData != null ? jsonDecode(cachedData) : null;
  }

  // Global rate limiting check
  static Future<void> _checkRateLimit() async {
    if (_lastApiCall != null) {
      final timeSinceLastCall = DateTime.now().difference(_lastApiCall!);
      if (timeSinceLastCall < _globalRateLimit) {
        final delay = _globalRateLimit - timeSinceLastCall;
        await Future.delayed(delay);
      }
    }
    _lastApiCall = DateTime.now();
  }

  // Headers with token (for protected endpoints)
  static Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();
    return {
      "Content-Type": "application/json",
      "Authorization": token ?? '',
    };
  }

  // Register User
  static Future<Map<String, dynamic>> registerUser({
    required String firstName,
    required String lastName,
    required String phone,
    required String email,
    required String password,
  }) async {
    final encodedFirstName = Uri.encodeComponent(firstName);
    final encodedLastName = Uri.encodeComponent(lastName);
    final encodedPhone = Uri.encodeComponent(phone);
    final encodedEmail = Uri.encodeComponent(email);
    final encodedPassword = Uri.encodeComponent(password);

    final url = Uri.parse(
      "$baseUrl/user?endpoint=register&firstname=$encodedFirstName&lastname=$encodedLastName&email=$encodedEmail&phone=$encodedPhone&password=$encodedPassword&password2=$encodedPassword"
    );
    
    try {
      final response = await http.get(
        url,
        headers: await _defaultHeaders(),
      );


      final data = jsonDecode(response.body);
      // Save token if returned and response is successful
      if (response.statusCode == 200 && data != null) {
        final prefs = await SharedPreferences.getInstance();
        
        // Handle different response structures safely
        if (data['data'] != null) {
          await prefs.setString('userData', jsonEncode(data['data']));
          
          if (data['data']['apikey'] != null) {
            await prefs.setString('apikey', data['data']['apikey']);
            await saveToken(data['data']['apikey']);
          }
        }
      }

      return data;
    } catch (e) {
      return {
        'status': 'error',
        'message': 'Registration failed: $e',
      };
    }
  }

  // Login User
  static Future<Map<String, dynamic>> loginUser({
    required String email,
    required String password,
  }) async {
    // Apply rate limiting before making the call
    await _checkRateLimit();

    final encodedEmail = Uri.encodeComponent(email);
    final encodedPassword = Uri.encodeComponent(password);

    final url = Uri.parse(
      "$baseUrl/user?endpoint=loginuser&email=$encodedEmail&password=$encodedPassword"
    );

    try {
      final response = await http
          .get(
            url,
            headers: {"API-KEY": ""},
          )
          .timeout(Duration(seconds: 30));

      // Handle rate limiting
      if (response.statusCode == 429) {
        return {
          'status': 'error',
          'message': 'Please wait a moment and try again.',
        };
      }

      // Handle non-200 status codes
      if (response.statusCode != 200) {
        return {
          'status': 'error',
          'message': 'Server error. Please try again later.',
        };
      }

      // Try to parse JSON response
      try {
        final data = jsonDecode(response.body);
        //save data to local storage
        final prefs = await SharedPreferences.getInstance();

        await prefs.setString('userData', jsonEncode(data['data']));
        await prefs.setString('apikey', data['data']['apikey']);
        await saveToken(data['data']['apikey']);

        return data;
      } catch (jsonError) {
        final data = jsonDecode(response.body);
        return data;
      }
    } catch (e) {
      return {
        'status': 'error',
        'message': 'Network error. Please check your connection.',
      };
    }
  }

  // Verify OTP (requires token)
  static Future<Map<String, dynamic>> verifyOtp({
    required String email,
    required String otp,
  }) async {
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'validateemailotp',
        'email': email,
        'otp': otp,
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  // Resend OTP (requires token)
  static Future<Map<String, dynamic>> resendOtp({required String email}) async {
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'sendemailotp',
        'email': email,
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  // Fetch dashboard stats (requires token)
  static Future<Map<String, dynamic>> fetchDashboardData() async {
    final url = Uri.parse("$baseUrl/dashboard");
    final response = await http.get(url, headers: await _authHeaders());
    return jsonDecode(response.body);
  }

  // Fetch livestreams (requires token) with persistent caching
  static Future<Map<String, dynamic>> fetchLivestreams() async {
    // Check if cached data is valid
    if (await _isCacheValid(_keyLivestreamsTime)) {
      final cachedData = await _loadFromCache(_keyLivestreams);
      if (cachedData != null) return cachedData;
    }

    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'live_streams',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    final result = jsonDecode(response.body);

    // Save to persistent cache on success
    if (response.statusCode == 200) {
      await _saveToCache(_keyLivestreams, _keyLivestreamsTime, result);
    }

    return result;
  }

  // Fetch devotionals (requires token) with persistent caching
  static Future<Map<String, dynamic>> fetchDevotionals() async {
    // Check if cached data is valid
    if (await _isCacheValid(_keyDevotionalsTime)) {
      final cachedData = await _loadFromCache(_keyDevotionals);
      if (cachedData != null) return cachedData;
    }

    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'devotionals',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    final result = jsonDecode(response.body);

    // Save to persistent cache on success
    if (response.statusCode == 200) {
      await _saveToCache(_keyDevotionals, _keyDevotionalsTime, result);
    }

    return result;
  }

  // Fetch current user profile (requires token)
  static Future<Map<String, dynamic>> fetchUserProfile() async {

    // Get user email from SharedPreferences for context
    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString('userEmail');

    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'getprofile',
        'email': userEmail ?? '',
      },
    );

    try {
      final response = await http.get(
        uri,
        headers: {
          'Authorization': (await _authHeaders())['Authorization']!,
        },
      );

      if (response.statusCode == 200) {
        try {
          final responseData = jsonDecode(response.body);
          
          return responseData;
        } catch (e) {
          return {'status': 'error', 'message': 'Invalid JSON response'};
        }
      } else {
        return {
          'status': 'error',
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {'status': 'error', 'message': 'Network error: $e'};
    }
  }

  // Fetch user training progress (requires token) with persistent caching
  static Future<Map<String, dynamic>> fetchTrainingProgress() async {
    // Check if cached data is valid
    if (await _isCacheValid(_keyTrainingProgressTime)) {
      final cachedData = await _loadFromCache(_keyTrainingProgress);
      if (cachedData != null) return cachedData;
    }

    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'user_devotional_progress',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    final result = jsonDecode(response.body);

    // Save to persistent cache on success
    if (response.statusCode == 200) {
      await _saveToCache(
        _keyTrainingProgress,
        _keyTrainingProgressTime,
        result,
      );
    }

    return result;
  }

  // Update user profile (requires token)
  static Future<Map<String, dynamic>> updateUserProfile({
    required String firstName,
    required String lastName,
    required String phone,
    String? address,
    String? occupation,
  }) async {
   // print('=== API SERVICE: updateUserProfile ===');
    await _checkRateLimit();

    Map<String, String> queryParams = {
      'endpoint': 'updateprofile',
      'table': 'users',
      'firstname': firstName,
      'lastname': lastName,
      'phone': phone,
    };

    // Add optional fields if provided
    if (address != null && address.isNotEmpty) queryParams['address'] = address;
    if (occupation != null && occupation.isNotEmpty) queryParams['occupation'] = occupation;

    final uri = Uri.parse('$baseUrl/admin').replace(queryParameters: queryParams);
    // print('API Request URI: $uri');
    // print('API Request Headers: ${await _authHeaders()}');
    
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    
    // print('API Response Status: ${response.statusCode}');
    // print('API Response Body: ${response.body}');
    
    return jsonDecode(response.body);
  }

  // Upload profile picture (requires token)
  static Future<Map<String, dynamic>> uploadProfilePicture(
    File imageFile,
  ) async {
    final url = Uri.parse("$baseUrl/user?endpoint=uploadfile");

    var request = http.MultipartRequest('POST', url);
    request.headers.addAll(await _authHeaders());
    request.fields['type'] = 'profile_picture';
    request.files.add(
      await http.MultipartFile.fromPath('file', imageFile.path),
    );

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();


    return jsonDecode(responseBody);
  }

  // Fetch upcoming events with persistent caching
  static Future<Map<String, dynamic>> fetchUpcomingEvents() async {
    // Check if cached data is valid
    if (await _isCacheValid(_keyEventsTime)) {
      final cachedData = await _loadFromCache(_keyEvents);
      if (cachedData != null) return cachedData;
    }

    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'cfn_meetings',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );


    final result = jsonDecode(response.body);

    // Save to persistent cache on success
    if (response.statusCode == 200) {
      await _saveToCache(_keyEvents, _keyEventsTime, result);
    }

    return result;
  }

  // Fetch new members (user_roles = 3) with persistent caching
  static Future<Map<String, dynamic>> fetchNewMembers() async {
    // Check if cached data is valid
    if (await _isCacheValid(_keyNewMembersTime)) {
      final cachedData = await _loadFromCache(_keyNewMembers);
      if (cachedData != null) return cachedData;
    }
    //
    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'users',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    final result = jsonDecode(response.body);

    // Save to persistent cache on success
    if (response.statusCode == 200) {
      await _saveToCache(_keyNewMembers, _keyNewMembersTime, result);
    }

    return result;
  }

  // Send welcome message to new member
  static Future<Map<String, dynamic>> sendWelcomeMessage({
    required int recipientId,
    required String message,
  }) async {
    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'insertentry',
        'table': 'notification',
        'recipient_id': recipientId.toString(),
        'message': message,
        'type': 'welcome',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  // Fetch prayer focus with DataManager
  static Future<Map<String, dynamic>> fetchPrayerFocus() async {
    return await DataManager.instance.getData('prayer_focus');
  }

  // Raw API call for DataManager
  static Future<Map<String, dynamic>> fetchPrayerFocusRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user?endpoint=selectentry"').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'prayer_focus',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  // Fetch verse of the day with local storage
  static Future<Map<String, dynamic>> fetchVerseOfTheDay() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('verse_of_the_day');

    if (cachedData != null) {
      try {
        final decoded = jsonDecode(cachedData);
        Map<String, dynamic> normalized;

        if (decoded is List) {
          normalized = {'status': 'success', 'data': decoded};
        } else if (decoded is Map<String, dynamic>) {
          normalized = Map<String, dynamic>.from(decoded);
        } else {
          // Unknown cached shape, fall through to network fetch
          normalized = {'status': 'error', 'message': 'Invalid cached data'};
        }

        final dataList = (normalized['data'] as List<dynamic>?) ?? [];
        if (dataList.isNotEmpty) {
          final now = DateTime.now();
          final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
          final idx = (dayOfYear - 1) % dataList.length;
          normalized['today_index'] = idx;
          normalized['today_item'] = dataList[idx];
        }

        // Debug: indicate cached verse being used
        try {
          // ignore: avoid_print
        } catch (_) {}

        return normalized;
      } catch (_) {
        // Ignore and continue to network fetch
      }
    }

    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'verse_of_the_day',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    // Debug: print raw server response
    try {

    } catch (_) {}

    final raw = jsonDecode(response.body);
    Map<String, dynamic> normalized;

    if (raw is List) {
      normalized = {'status': 'success', 'data': raw};
    } else if (raw is Map<String, dynamic>) {
      normalized = Map<String, dynamic>.from(raw);
    } else {
      normalized = {'status': 'error', 'message': 'Invalid server response'};
    }

    if (response.statusCode == 200) {
      try {
        final dataList = (normalized['data'] as List<dynamic>?) ?? [];
        if (dataList.isNotEmpty) {
          final now = DateTime.now();
          final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
          final idx = (dayOfYear - 1) % dataList.length;
          normalized['today_index'] = idx;
          normalized['today_item'] = dataList[idx];
        }
      } catch (_) {}

      await prefs.setString('verse_of_the_day', jsonEncode(normalized));
    }

    return normalized;
  }

  // Fetch community spotlight with local storage
  static Future<Map<String, dynamic>> fetchCommunitySpotlight() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('community_spotlight');

    if (cachedData != null) {
      // Return cached data immediately and refresh in background
      _backgroundRefreshEntry(
        'community_spotlight',
        'community_spotlight',
        'community_spotlight_time',
      );
      return jsonDecode(cachedData);
    }

    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'community_spotlight',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) {
      await prefs.setString('community_spotlight', jsonEncode(data));
    }

    return data;
  }

  // Fetch free books (type = '0') for library with caching
  static Future<Map<String, dynamic>> fetchFreeBooks() async {
   // print('=== FETCH FREE BOOKS API ===');
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('cached_books');

    if (cachedData != null) {
      //print('Using cached books data');
      // Return cached data immediately and refresh silently
      _backgroundRefreshEntry('books', 'cached_books', 'cached_books_time');
      return jsonDecode(cachedData);
    }

    await _checkRateLimit();

    final url = Uri.parse('$baseUrl/user?endpoint=selectentry');
    // print('Books API Request URL: $url');
    // print('Books API Request Headers: ${await _authHeaders()}');
    // print('Books API Request Body: ${jsonEncode({"table": "books"})}');
    
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'books',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    // print('Books API Response Status: ${response.statusCode}');
    // print('Books API Response Body: ${response.body}');

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) {
     // print('Caching books data');
      await prefs.setString('cached_books', jsonEncode(data));
    }

    return data;
  }

  // Fetch premium books (type = '1') for marketplace
  static Future<Map<String, dynamic>> fetchPremiumBooks() async {
   // print('=== FETCH PREMIUM BOOKS API ===');
    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'books',
      },
    );
    // print('Premium Books API Request URI: $uri');
    // print('Premium Books API Request Headers: ${await _authHeaders()}');
    
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    // print('Premium Books API Response Status: ${response.statusCode}');
    // print('Premium Books API Response Body: ${response.body}');

    return jsonDecode(response.body);
  }

  // Fetch videos with caching
  static Future<Map<String, dynamic>> fetchVideos() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('cached_videos');

    if (cachedData != null) {
      // Return cached data immediately and refresh in background
      _backgroundRefreshEntry('videos', 'cached_videos', 'cached_videos_time');
      return jsonDecode(cachedData);
    }

    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'videos',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    final data = jsonDecode(response.body);
    if (response.statusCode == 200) {
      await prefs.setString('cached_videos', jsonEncode(data));
    }

    return data;
  }

  // Clear specific cache data on refresh
  static Future<void> clearDashboardCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('prayer_focus');
    await prefs.remove('verse_of_the_day');
    await prefs.remove('community_spotlight');
  }

  // Process donation payment
  static Future<Map<String, dynamic>> processDonation({
    required double amount,
    required String currency,
    required String paymentMethod,
    required String donorEmail,
    String? campaignId,
  }) async {
    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'insertentry',
        'table': 'donations',
        'amount': amount.toString(),
        'currency': currency,
        'payment_method': paymentMethod,
        'donor_email': donorEmail,
        'campaign_id': campaignId ?? '',
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    return jsonDecode(response.body);
  }

  // Initialize Stripe payment
  static Future<Map<String, dynamic>> initializeStripePayment({
    required double amount,
    required String currency,
  }) async {
    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/payments/stripe/create-intent').replace(
      queryParameters: {
        'amount': ((amount * 100).toInt()).toString(),
        'currency': currency.toLowerCase(),
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    return jsonDecode(response.body);
  }

  // Initialize PayPal payment
  static Future<Map<String, dynamic>> initializePayPalPayment({
    required double amount,
    required String currency,
  }) async {
    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/payments/paypal/create-order').replace(
      queryParameters: {
        'amount': amount.toString(),
        'currency': currency,
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );

    return jsonDecode(response.body);
  }

  // Reset password (uses email or phone identifier)
  static Future<Map<String, dynamic>> resetPassword({
    required String identifier,
    required String newPassword,
    required String newPassword2,
  }) async {
    await _checkRateLimit();

    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'createpassword',
        'email': identifier,
        'password': newPassword,
        'password2': newPassword2,
      },
    );

    try {
      final response = await http
          .get(uri, headers: _defaultHeaders())
          .timeout(const Duration(seconds: 30));

      // Debug: print response
      // ignore: avoid_print
      //print('ResetPassword response status: ${response.statusCode}');
      // ignore: avoid_print
     // print('ResetPassword response body: ${response.body}');

      if (response.statusCode != 200) {
        return {
          'status': 'error',
          'message': 'Server error (${response.statusCode})',
          'raw': response.body,
        };
      }

      try {
        final data = jsonDecode(response.body);
        return data is Map<String, dynamic>
            ? data
            : {'status': 'success', 'data': data};
      } catch (jsonError) {
        return {
          'status': 'error',
          'message': 'Invalid server response',
          'raw': response.body,
        };
      }
    } catch (e) {
      return {'status': 'error', 'message': 'Network error: $e'};
    }
  }

  // Raw API methods for DataManager
  static Future<Map<String, dynamic>> fetchVerseOfTheDayRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'verse_of_the_day',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> fetchCommunitySpotlightRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'community_spotlight',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> fetchTrainingProgramsRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'training_programs',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> fetchTrainingModulesRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'training_modules',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> fetchLivestreamsRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'live_streams',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> fetchDevotionalsRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'devotionals',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> fetchUpcomingEventsRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'cfn_meetings',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> fetchNewMembersRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'users',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> fetchFreeBooksRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'books',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> fetchPremiumBooksRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'books',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  static Future<Map<String, dynamic>> fetchVideosRaw() async {
    await _checkRateLimit();
    final uri = Uri.parse('$baseUrl/user').replace(
      queryParameters: {
        'endpoint': 'selectentry',
        'table': 'videos',
      },
    );
    final response = await http.get(
      uri,
      headers: {
        'Authorization': (await _authHeaders())['Authorization']!,
      },
    );
    return jsonDecode(response.body);
  }

  // Manual refresh methods
  static Future<void> manualRefresh(String dataType) async {
    await DataManager.instance.manualRefresh(dataType);
  }

  static Future<void> manualRefreshAll() async {
    await DataManager.instance.manualRefreshAll();
  }

  // Stream to notify listeners when a cache entry is updated by background refresh
  static final StreamController<String> _cacheUpdateController =
      StreamController<String>.broadcast();
  static Stream<String> get onCacheUpdated => _cacheUpdateController.stream;

  // Background refresh helper: fetch a table and update cache silently
  static Future<void> _backgroundRefreshEntry(
    String table,
    String dataKey,
    String timeKey,
  ) async {
    try {
      await _checkRateLimit();
      final url = Uri.parse('$baseUrl/user').replace(
        queryParameters: {
          'endpoint': 'selectentry',
          'table': table,
        },
      );
      final response = await http
          .get(
            url,
            headers: {
              'Authorization': (await _authHeaders())['Authorization']!,
            },
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(dataKey, jsonEncode(result));
        await prefs.setString(timeKey, DateTime.now().toIso8601String());
        // Notify listeners that a cache key was updated
        try {
          _cacheUpdateController.add(dataKey);
        } catch (_) {}
      }
    } catch (e) {
      // Silent failure: do not interrupt UI
    }
  }
}
