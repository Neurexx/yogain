import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga/models.dart';
import 'package:yoga/screens/session_preview_screen.dart';
import 'package:yoga/screens/yoga_session_screen.dart';




class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<YogaSession> sessions = [];
  int currentStreak = 0;
  int totalSessions = 0;

  @override
  void initState() {
    super.initState();
    loadSessions();
    loadStats();
  }

  Future<void> loadSessions() async {
    try {
    final manifestContent = await rootBundle.loadString('AssetManifest.json');
    final Map<String, dynamic> manifestMap = json.decode(manifestContent);

    final jsonFiles = manifestMap.keys
        .where((String key) => key.startsWith('assets/json/') && key.endsWith('.json'))
        .toList();

    final loadedSessions = <YogaSession>[];
    for (final path in jsonFiles) {
      final jsonString = await rootBundle.loadString(path);
      final session = YogaSession.fromJson(json.decode(jsonString));
      loadedSessions.add(session);
    }

    setState(() {
      sessions = loadedSessions;
    });
  } catch (e) {
    print('Error loading sessions: $e');
  }
  }

  Future<void> loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      currentStreak = prefs.getInt('current_streak') ?? 0;
      totalSessions = prefs.getInt('total_sessions') ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('Yogain', style: TextStyle(fontWeight: FontWeight.w300)),
        backgroundColor: Colors.teal[600],
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats Cards
            Row(
              children: [
                Expanded(
                  child: _buildStatCard('Current Streak', '$currentStreak days', Icons.local_fire_department, Colors.orange),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: _buildStatCard('Total Sessions', '$totalSessions', Icons.fitness_center, Colors.teal),
                ),
              ],
            ),
            SizedBox(height: 30),
            
            // Available Sessions
            Text(
              'Available Sessions',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.grey[800]),
            ),
            SizedBox(height: 16),
            
            ...sessions.map((session) => _buildSessionCard(session)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        ],
      ),
    );
  }

  Widget _buildSessionCard(YogaSession session) {
    final totalDuration = session.sequence.fold<int>(0, (sum, item) {
      if (item.type == 'loop' && item.iterations != null) {
        return sum + (item.durationSec * item.iterations!);
      }
      return sum + item.durationSec;
    });

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.teal[300]!, Colors.teal[600]!],
              ),
            ),
            child: Center(
              child: Icon(Icons.self_improvement, size: 80, color: Colors.white),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  session.metadata.title,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 8),
                Text(
                  session.metadata.category.replaceAll('_', ' ').toUpperCase(),
                  style: TextStyle(fontSize: 12, color: Colors.teal[600], fontWeight: FontWeight.w500),
                ),
                SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Text('${(totalDuration / 60).ceil()} min', style: TextStyle(color: Colors.grey[600])),
                    SizedBox(width: 16),
                    Icon(Icons.speed, size: 16, color: Colors.grey[600]),
                    SizedBox(width: 4),
                    Text(session.metadata.tempo, style: TextStyle(color: Colors.grey[600])),
                  ],
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => SessionPreviewScreen(session: session),
                            ),
                          );
                        },
                        child: Text('Preview'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey[200],
                          foregroundColor: Colors.grey[700],
                          elevation: 0,
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => YogaSessionScreen(session: session),
                            ),
                          );
                        },
                        child: Text('Start Session'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal[600],
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}