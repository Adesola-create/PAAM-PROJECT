import 'package:flutter/material.dart';
import 'constants.dart';
import 'livestream_screen.dart';

class MeetingsScreen extends StatefulWidget {
  const MeetingsScreen({super.key});

  @override
  State<MeetingsScreen> createState() => _MeetingsScreenState();
}

class _MeetingsScreenState extends State<MeetingsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Live Stream",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                "Watch live services and events",
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              const SizedBox(height: 24),

              // Live Now Section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: primaryColor, width: 1),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.live_tv, color: Colors.black, size: 40),
                    const SizedBox(height: 12),
                    const Text(
                      "Live Now",
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      "Sunday Service - Pastor John",
                      style: TextStyle(color: Colors.black87),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => LivestreamScreen()),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 45),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.play_arrow, size: 20),
                          SizedBox(width: 8),
                          Text(
                            "Watch Live",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Tab Bar
              TabBar(
                controller: _tabController,
                labelColor: primaryColor,
                unselectedLabelColor: Colors.grey,
                indicatorColor: primaryColor,
                tabs: const [
                  Tab(text: "Upcoming"),
                  Tab(text: "Past Events"),
                ],
              ),
              const SizedBox(height: 12),

              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    // Upcoming Streams Tab
                    ListView(
                      children: [
                        _buildStreamCard(
                          context,
                          "Sunday Service",
                          "Dec 24, 2023 • 10:00 AM",
                          "Pastor John will be leading today's service",
                          Icons.church,
                          true,
                        ),
                        _buildStreamCard(
                          context,
                          "Bible Study Live",
                          "Dec 26, 2023 • 7:00 PM",
                          "Romans Chapter 9 discussion",
                          Icons.book,
                          false,
                        ),
                        _buildStreamCard(
                          context,
                          "Prayer Stream",
                          "Dec 28, 2023 • 6:30 PM",
                          "Weekly prayer and fellowship",
                          Icons.favorite,
                          false,
                        ),
                        _buildStreamCard(
                          context,
                          "Youth Live",
                          "Dec 30, 2023 • 4:00 PM",
                          "Games, worship, and testimonies",
                          Icons.group,
                          false,
                        ),
                      ],
                    ),
                    // Past Events Tab
                    ListView(
                      children: [
                        _buildPastStreamCard(
                          context,
                          "Sunday Service",
                          "Dec 17, 2023 • 10:00 AM",
                          "Pastor John's message on faith and hope",
                          Icons.church,
                          "1:45:30",
                        ),
                        _buildPastStreamCard(
                          context,
                          "Bible Study",
                          "Dec 19, 2023 • 7:00 PM",
                          "Romans Chapter 8 discussion",
                          Icons.book,
                          "1:12:15",
                        ),
                        _buildPastStreamCard(
                          context,
                          "Prayer Meeting",
                          "Dec 21, 2023 • 6:30 PM",
                          "Community prayer and testimonies",
                          Icons.favorite,
                          "45:20",
                        ),
                        _buildPastStreamCard(
                          context,
                          "Youth Fellowship",
                          "Dec 16, 2023 • 4:00 PM",
                          "Youth worship and games",
                          Icons.group,
                          "2:10:45",
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStreamCard(
    BuildContext context,
    String title,
    String time,
    String description,
    IconData icon,
    bool isLive,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isLive ? primaryColor : Colors.grey.shade300,
          width: isLive ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isLive ? primaryColor : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: isLive ? Colors.white : Colors.grey[600],
            size: 24,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
            if (isLive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  "LIVE",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              time,
              style: TextStyle(
                color: primaryColor,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
          ],
        ),
        trailing: ElevatedButton(
          onPressed: () {
            if (isLive) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) =>  LivestreamScreen()),
              );
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: isLive ? primaryColor : Colors.grey.shade200,
            foregroundColor: isLive ? Colors.white : Colors.grey[700],
            minimumSize: const Size(60, 35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(
            isLive ? "Watch" : "Notify Me",
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  Widget _buildPastStreamCard(
    BuildContext context,
    String title,
    String time,
    String description,
    IconData icon,
    String duration,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: Colors.grey[600],
            size: 24,
          ),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              time,
              style: TextStyle(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              "Duration: $duration",
              style: TextStyle(color: primaryColor, fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        trailing: ElevatedButton(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) =>  LivestreamScreen()),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            minimumSize: const Size(60, 35),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: const Text(
            "Watch",
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}

