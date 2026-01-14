import 'package:flutter/material.dart';
import 'constants.dart';
import 'event.dart';

class EventDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> event;

  const EventDetailsScreen({super.key, required this.event});

  @override
  State<EventDetailsScreen> createState() => _EventDetailsScreenState();
}

class _EventDetailsScreenState extends State<EventDetailsScreen> {
  Map<String, dynamic>? _eventDetails;
  bool _isLoading = true;
  bool _isRegistered = false;

  @override
  void initState() {
    super.initState();
    _loadEventDetails();
  }

  Future<void> _loadEventDetails() async {
    setState(() {
      _eventDetails = widget.event;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text('Event Details'),
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: CircularProgressIndicator(color: primaryColor),
        ),
      );
    }

    final event = _eventDetails!;
    final startTime = DateTime.parse(event['startTime'] ?? DateTime.now().toIso8601String());
    final endTime = DateTime.parse(event['endTime'] ?? DateTime.now().add(Duration(hours: 2)).toIso8601String());

    return Scaffold(
      appBar: AppBar(
        title: Text(event['title'] ?? 'Event', style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Event Header
           

            // Event Details
            Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   SizedBox(height: 8),
                    Text(
                      event['subtitle'],
                      textAlign: TextAlign.justify,
                      style: TextStyle(
                        fontSize: 18,
                        fontStyle: FontStyle.italic,
                        color: Colors.black87,
                      ),
                    ),
                     if (event['description']?.isNotEmpty == true) ...[
                    SizedBox(height: 8),
                    Text(
                      'Event Information',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      event['description'],
                      textAlign: TextAlign.justify,
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.black54,
                      ),
                    ),
                  ],
  SizedBox(height: 28),
                    Text(
                      'Event Schedule',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                      SizedBox(height: 12),
                  // Date & Time in one row
                  Row(
                    children: [
                      Expanded(
                        child: _buildDetailRow(
                          Icons.calendar_today,
                          'Date',
                          '${startTime.day}/${startTime.month}/${startTime.year}',
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: _buildDetailRow(
                          Icons.access_time,
                          'Time',
                          '${_formatTime(startTime)} - ${_formatTime(endTime)}',
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 20),

                  // Location
                  if (event['location']?.isNotEmpty == true)
                    _buildDetailRow(
                      Icons.location_on,
                      'Location',
                      event['location'],
                    ),

                  SizedBox(height: 20),

                  // Organizer
                  if (event['organizer']?.isNotEmpty == true)
                    _buildDetailRow(
                      Icons.person,
                      'Organizer',
                      event['organizer'],
                    ),

                  SizedBox(height: 20),

                  // Contact
                  if (event['contact']?.isNotEmpty == true)
                    _buildDetailRow(
                      Icons.phone,
                      'Contact',
                      event['contact'],
                    ),

                  SizedBox(height: 20),

                  // Capacity
                  if (event['capacity'] != null)
                    _buildDetailRow(
                      Icons.people,
                      'Capacity',
                      '${event['capacity']} attendees',
                    ),

                  SizedBox(height: 20),

                  // Requirements
                  if (event['requirements']?.isNotEmpty == true) ...[
                    Text(
                      'Requirements',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        event['requirements'],
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
                          height: 1.5,
                        ),
                      ),
                    ),
                    SizedBox(height: 30),
                  ],

                  // Register Button
                  if (startTime.isAfter(DateTime.now()))
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => EventScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          padding: EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          'View All Events',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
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
    );
  }

  Widget _buildDetailRow(IconData icon, String title, String content) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: primaryColor,
            size: 20,
          ),
        ),
        SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 4),
              Text(
                content,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime time) {
    int hour = time.hour;
    int minute = time.minute;
    String period = hour >= 12 ? 'PM' : 'AM';
    
    if (hour > 12) {
      hour -= 12;
    } else if (hour == 0) {
      hour = 12;
    }
    
    return '$hour:${minute.toString().padLeft(2, '0')} $period';
  }

  void _registerForEvent() {
    setState(() {
      _isRegistered = true;
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Successfully registered for ${_eventDetails!['title']}!'),
        backgroundColor: primaryColor,
      ),
    );
  }
}