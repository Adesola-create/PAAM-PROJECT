import 'package:flutter/material.dart';
import 'constants.dart';
import 'services/local_storage_service.dart';
// import 'services/api_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'event_details_screen.dart';

class EventScreen extends StatefulWidget {
  const EventScreen({super.key});

  @override
  _EventScreenState createState() => _EventScreenState();
}

class _EventScreenState extends State<EventScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late LocalStorageService _storageService;
  List<Event> upcomingEvents = [];
  List<Event> pastEvents = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initializeData();
  }

  Future<void> _initializeData() async {
    _storageService = await LocalStorageService.getInstance();
    _loadEvents();
    _fetchEventsFromAPI();
  }

  Future<void> _fetchEventsFromAPI() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final apiKey = prefs.getString('apikey');

      final response = await http.get(
        Uri.parse('https://v1.paamintl.org/user?endpoint=selectentry&table=events'),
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
                      DateTime.now().add(Duration(hours: 2)).toIso8601String(),
                  'location': event['location'] ?? 'TBA',
                  'type': 'event',
                  'registeredCount': 0,
                  'maxCapacity': 100,
                },
              )
              .toList();

          await _storageService.saveEvents(apiEvents);
          _loadEvents();
        }
      }
    } catch (e) {
      //print('Error fetching events: $e');
    }
  }

  void _loadEvents() {
    final eventsData = _storageService.getEvents();
    final now = DateTime.now();

    setState(() {
      upcomingEvents = eventsData
          .where((data) => DateTime.parse(data['startTime']).isAfter(now))
          .map((data) => Event.fromMap(data))
          .toList();

      pastEvents = eventsData
          .where((data) => DateTime.parse(data['startTime']).isBefore(now))
          .map((data) => Event.fromMap(data))
          .toList();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('Events'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            Tab(text: 'Upcoming'),
            Tab(text: 'Past Events'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildUpcomingEvents(), _buildPastEvents()],
      ),
    );
  }

  Widget _buildUpcomingEvents() {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Quick Stats
          // Container(
          //   width: double.infinity,
          //   padding: EdgeInsets.all(20),
          //   decoration: BoxDecoration(
          //     color: primaryColor,
          //     borderRadius: BorderRadius.only(
          //       bottomLeft: Radius.circular(30),
          //       bottomRight: Radius.circular(30),
          //     ),
          //   ),
          //   child: Row(
          //     mainAxisAlignment: MainAxisAlignment.spaceAround,
          //     children: [
          //       _buildStatCard('This Month', '${upcomingEvents.length}', Icons.event),
          //       _buildStatCard('Registered', '${upcomingEvents.fold(0, (sum, e) => sum + e.registeredCount)}', Icons.people),
          //       _buildStatCard('Next Event', '${_getNextEventDays()} days', Icons.schedule),
          //     ],
          //   ),
          // ),
          SizedBox(height: 20),

          // Events List
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Upcoming Events',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 15),

                upcomingEvents.isEmpty
                    ? _buildEmptyState(
                        icon: Icons.event_available,
                        title: 'No Upcoming Events',
                        message:
                            'Stay tuned! New events will be announced soon.',
                      )
                    : Column(
                        children: upcomingEvents
                            .map((event) => _buildEventCard(event, true))
                            .toList(),
                      ),

                SizedBox(height: 20),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPastEvents() {
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Past Events',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            SizedBox(height: 15),

            pastEvents.isEmpty
                ? _buildEmptyState(
                    icon: Icons.history,
                    title: 'No Past Events',
                    message:
                        'Previous events will appear here once they are completed.',
                  )
                : Column(
                    children: pastEvents
                        .map((event) => _buildEventCard(event, false))
                        .toList(),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 20),
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEventCard(Event event, bool isUpcoming) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => EventDetailsScreen(
              event: {
                'title': event.title,
                'description': event.description,
                'subtitle': event.subtitle,
                'startTime': event.startTime.toIso8601String(),
                'endTime': event.endTime.toIso8601String(),
                'location': event.location,
                'type': event.type,
                'registeredCount': event.registeredCount,
                'maxCapacity': event.maxCapacity,
              },
            ),
          ),
        );
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: primaryColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          children: [
            // Event Header
            Container(
              padding: EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: _getEventColor(event.type).withOpacity(0.1),
                borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _getEventColor(event.type).withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getEventIcon(event.type),
                      color: _getEventColor(event.type),
                      size: 24,
                    ),
                  ),
                  SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          event.subtitle,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Event Details
            Padding(
              padding: EdgeInsets.all(15),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      SizedBox(width: 8),
                      Text(
                        '${event.startTime.day}/${event.startTime.month}/${event.startTime.year}',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                      SizedBox(width: 20),
                      Icon(
                        Icons.access_time,
                        size: 16,
                        color: Colors.grey[600],
                      ),
                      SizedBox(width: 8),
                      Text(
                        '${event.startTime.hour}:${event.startTime.minute.toString().padLeft(2, '0')} - ${event.endTime.hour}:${event.endTime.minute.toString().padLeft(2, '0')}',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  if (event.location.isNotEmpty) ...[
                    SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 16,
                          color: Colors.grey[600],
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            event.location,
                            style: TextStyle(color: Colors.grey[600]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getEventColor(String type) {
    switch (type) {
      case 'workshop':
        return Colors.blue;
      case 'fellowship':
        return Colors.purple;
      case 'prayer':
        return Colors.green;
      case 'study':
        return Colors.orange;
      case 'charity':
        return Colors.red;
      case 'retreat':
        return Colors.teal;
      default:
        return primaryColor;
    }
  }

  IconData _getEventIcon(String type) {
    switch (type) {
      case 'workshop':
        return Icons.work;
      case 'fellowship':
        return Icons.people;
      case 'prayer':
        return Icons.self_improvement;
      case 'study':
        return Icons.book;
      case 'charity':
        return Icons.volunteer_activism;
      case 'retreat':
        return Icons.nature;
      default:
        return Icons.event;
    }
  }
}

class Event {
  final String title;
  final String description;
  final String subtitle;
  final DateTime startTime;
  final DateTime endTime;
  final String location;
  final String type;
  final int registeredCount;
  final int maxCapacity;

  Event(
    this.title,
    this.description,
    this.subtitle,
    this.startTime,
    this.endTime,
    this.location,
    this.type,
    this.registeredCount,
    this.maxCapacity,
  );

  factory Event.fromMap(Map<String, dynamic> map) {
    return Event(
      map['title'] ?? '',
      map['description'] ?? '',
      map['subtitle'] ?? '',
      DateTime.parse(map['startTime']),
      DateTime.parse(map['endTime']),
      map['location'] ?? '',
      map['type'] ?? '',
      map['registeredCount'] ?? 0,
      map['maxCapacity'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'subtitle': subtitle,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'location': location,
      'type': type,
      'registeredCount': registeredCount,
      'maxCapacity': maxCapacity,
    };
  }
}
