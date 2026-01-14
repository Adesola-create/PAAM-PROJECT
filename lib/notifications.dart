import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants.dart';
import 'services/api_service.dart';
import 'services/local_storage_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class NotificationModel {
  final int id;
  final int sender;
  final int receiver;
  final int type;
  final String message;
  final String created;
  final int status;
  final String? title;

  NotificationModel({
    required this.id,
    required this.sender,
    required this.receiver,
    required this.type,
    required this.message,
    required this.created,
    required this.status,
    this.title,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'],
      sender: json['sender'],
      receiver: json['receiver'],
      type: json['type'],
      message: json['message'],
      created: json['created'],
      status: json['status'],
      title: json['title'],
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<NotificationModel> notifications = [];
  bool isLoading = true;
  String? error;
  late LocalStorageService _storageService;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    _storageService = await LocalStorageService.getInstance();
    await _loadSavedNotifications();
    _fetchNotificationsSilently();
  }

  Future<void> _loadSavedNotifications() async {
    final savedNotifications = await _storageService.getNotifications();
    if (savedNotifications.isNotEmpty) {
      setState(() {
        notifications = savedNotifications.map((n) => NotificationModel(
          id: n['id'],
          sender: n['sender'] ?? 0,
          receiver: n['receiver'] ?? 0,
          type: n['type'] ?? 0,
          message: n['message'] ?? '',
          created: n['created'] ?? '',
          status: n['status'] ?? 0,
          title: n['title'],
        )).toList();
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _fetchNotificationsSilently() async {
    try {
      final url = Uri.parse("${ApiService.baseUrl}/user").replace(
        queryParameters: {
          'endpoint': 'selectentry',
          'table': 'notification',
        },
      );
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey') ?? '';
      final response = await http.get(
        url,
        headers: {
          'Authorization': apiKey,
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success' && data['data'] != null) {
          final newNotifications = (data['data'] as List)
              .map((item) => NotificationModel.fromJson(item))
              .toList();
          
          // Save to local storage
          final notificationMaps = newNotifications.map((n) => {
            'id': n.id,
            'sender': n.sender,
            'receiver': n.receiver,
            'type': n.type,
            'message': n.message,
            'created': n.created,
            'status': n.status,
            'title': n.title,
          }).toList();
          await _storageService.saveNotifications(notificationMaps);
          
          setState(() {
            notifications = newNotifications;
            isLoading = false;
            error = null;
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
      if (notifications.isEmpty) {
        setState(() {
          error = 'Network error: $e';
          isLoading = false;
        });
      }
    }
  }

  Future<void> fetchNotifications() async {
    setState(() {
      isLoading = true;
      error = null;
    });
    await _fetchNotificationsSilently();
  }

  Future<Map<String, String>> _authHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final apiKey = prefs.getString('apikey') ?? '';
    return {
      "Content-Type": "application/json",
      "Authorization": apiKey,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                isLoading = true;
                error = null;
              });
              fetchNotifications();
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Notifications &\nUpdates",
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Colors.black,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Stay updated with the latest announcements, prayer requests, and community activities.",
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: _buildNotificationsList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationsList() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Error loading notifications',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              error!,
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  isLoading = true;
                  error = null;
                });
                fetchNotifications();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }
    
    if (notifications.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_none, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No notifications yet',
              style: TextStyle(fontSize: 18, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              'Check back later for updates',
              style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: fetchNotifications,
      child: ListView.builder(
        itemCount: notifications.length,
        itemBuilder: (context, index) {
          final notification = notifications[index];
          return _buildNotificationTile(notification);
        },
      ),
    );
  }



  Widget _buildNotificationTile(NotificationModel notification) {
    IconData icon = _getNotificationIcon(notification.type);
    String timeAgo = _getTimeAgo(notification.created);
    
    return FutureBuilder<List<String>>(
      future: _storageService.getReadNotificationIds(),
      builder: (context, snapshot) {
        final readIds = snapshot.data ?? [];
        final isRead = readIds.contains(notification.id.toString());
        
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isRead ? Colors.grey[50] : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: isRead ? null : Border.all(color: primaryColor.withOpacity(0.3), width: 1),
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
          ),
          child: ListTile(
            leading: Stack(
              children: [
                CircleAvatar(
                  backgroundColor: primaryColor.withOpacity(0.1),
                  child: Icon(icon, color: primaryColor),
                ),
                if (!isRead)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            title: Text(
              notification.title ?? 'Notification',
              style: TextStyle(
                fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                fontSize: 14,
                color: isRead ? Colors.grey[700] : Colors.black,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.message,
                  style: TextStyle(
                    fontSize: 13,
                    color: isRead ? Colors.grey[600] : Colors.black87,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '$timeAgo  | ${notification.created}',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
            isThreeLine: true,
            onTap: () async {
              if (!isRead) {
                await _storageService.markNotificationAsRead(notification.id.toString());
                setState(() {}); // Refresh UI
              }
              _showNotificationDetails(notification);
            },
          ),
        );
      },
    );
  }



  IconData _getNotificationIcon(int type) {
    switch (type) {
      case 1:
        return Icons.campaign; // General announcement
      case 2:
        return Icons.person; // Personal notification
      default:
        return Icons.notifications;
    }
  }



  String _getTimeAgo(String dateString) {
    try {
      DateTime notificationDate = DateTime.parse(dateString);
      DateTime now = DateTime.now();
      Duration difference = now.difference(notificationDate);

      if (difference.inDays > 0) {
        return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
      } else if (difference.inHours > 0) {
        return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
      } else {
        return 'Just now';
      }
    } catch (e) {
      return dateString;
    }
  }



  void _showNotificationDetails(NotificationModel notification) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(notification.title ?? 'Notification'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notification.message,
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 16),
              Text(
                '${_getTimeAgo(notification.created)} | ${notification.created}',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}