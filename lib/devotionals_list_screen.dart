import 'package:flutter/material.dart';
import 'constants.dart';
import 'services/devotional_service.dart';
import 'services/api_service.dart';
import 'devotional_screen.dart';

class DevotionalsListScreen extends StatefulWidget {
  const DevotionalsListScreen({super.key});

  @override
  State<DevotionalsListScreen> createState() => _DevotionalsListScreenState();
}

class _DevotionalsListScreenState extends State<DevotionalsListScreen> {
  List<Devotional> devotionals = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDevotionals();
  }

  Future<void> _loadDevotionals() async {
    try {
      final response = await ApiService.fetchDevotionals();
      if (response['status'] == 'success') {
        final List<dynamic> data = response['data'] ?? [];
        setState(() {
          devotionals = data.map((json) => Devotional.fromJson(json)).toList();
          isLoading = false;
        });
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Daily Devotionals'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadDevotionals,
            icon: Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : devotionals.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.book_outlined, size: 80, color: Colors.grey[400]),
                      SizedBox(height: 16),
                      Text(
                        'No Devotionals Available',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Devotionals will appear here once they are added to the system.',
                        style: TextStyle(fontSize: 16, color: Colors.grey[500]),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _loadDevotionals,
                        style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                        child: Text('Refresh', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadDevotionals,
                  color: primaryColor,
                  child: ListView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: devotionals.length,
                    itemBuilder: (context, index) {
                    final devotional = devotionals[index];
                    return Card(
                      margin: EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: primaryColor,
                          child: Text(
                            '${devotional.daySequence}',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(
                          devotional.title,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          devotional.content.length > 100
                              ? '${devotional.content.substring(0, 100)}...'
                              : devotional.content,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: devotional.audioUrl != null
                            ? Icon(Icons.volume_up, color: primaryColor)
                            : null,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DevotionalScreen(),
                            ),
                          );
                        },
                      ),
                    );
                    },
                  ),
                ),
    );
  }
}