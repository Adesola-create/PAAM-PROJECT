import 'package:flutter/material.dart';
import 'constants.dart';

class BadgesScreen extends StatelessWidget {
  final List<Badge> badges = [
    Badge('First Steps', 'Complete your first training module', Icons.baby_changing_station, true, Colors.green),
    Badge('Scholar', 'Complete 5 training modules', Icons.school, true, Colors.blue),
    Badge('Community Builder', 'Join 3 community discussions', Icons.people, false, Colors.orange),
    Badge('Prayer Warrior', 'Complete 7 days of prayer focus', Icons.self_improvement, true, Colors.purple),
    Badge('Generous Heart', 'Make your first donation', Icons.favorite, false, Colors.red),
    Badge('Faithful Reader', 'Read verse of the day for 30 days', Icons.book, false, Colors.indigo),
    Badge('Event Attendee', 'Attend your first community event', Icons.event, false, Colors.teal),
    Badge('Mentor', 'Help 3 new members', Icons.supervisor_account, false, Colors.brown),
  ];

   BadgesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final earnedBadges = badges.where((badge) => badge.isEarned).toList();
    final availableBadges = badges.where((badge) => !badge.isEarned).toList();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('Badges & Achievements'),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Progress Header
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: primaryColor,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    '${earnedBadges.length}/${badges.length}',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    'Badges Earned',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.white70,
                    ),
                  ),
                  SizedBox(height: 15),
                  LinearProgressIndicator(
                    value: earnedBadges.length / badges.length,
                    backgroundColor: Colors.white30,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    minHeight: 8,
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 20),
            
            // Earned Badges Section
            if (earnedBadges.isNotEmpty) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Earned Badges',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 15),
              GridView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 20),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  childAspectRatio: 0.85,
                ),
                itemCount: earnedBadges.length,
                itemBuilder: (context, index) {
                  return _buildBadgeCard(earnedBadges[index], true);
                },
              ),
              SizedBox(height: 30),
            ],
            
            // Available Badges Section
            if (availableBadges.isNotEmpty) ...[
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Available Badges',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 15),
              GridView.builder(
                shrinkWrap: true,
                physics: NeverScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: 20),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 15,
                  mainAxisSpacing: 15,
                  childAspectRatio: 0.85,
                ),
                itemCount: availableBadges.length,
                itemBuilder: (context, index) {
                  return _buildBadgeCard(availableBadges[index], false);
                },
              ),
            ],
            
            SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildBadgeCard(Badge badge, bool isEarned) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: isEarned ? badge.color.withOpacity(0.2) : Colors.grey.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                badge.icon,
                size: 24,
                color: isEarned ? badge.color : Colors.grey,
              ),
            ),
            SizedBox(height: 8),
            Text(
              badge.name,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isEarned ? Colors.black87 : Colors.grey,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            SizedBox(height: 4),
            Expanded(
              child: Text(
                badge.description,
                style: TextStyle(
                  fontSize: 10,
                  color: isEarned ? Colors.black54 : Colors.grey,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isEarned) ...[
              SizedBox(height: 4),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Earned',
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class Badge {
  final String name;
  final String description;
  final IconData icon;
  final bool isEarned;
  final Color color;

  Badge(this.name, this.description, this.icon, this.isEarned, this.color);
}
