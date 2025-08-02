import 'package:flutter/material.dart';
import 'package:yoga/models.dart';
import 'package:yoga/screens/yoga_session_screen.dart';

class SessionPreviewScreen extends StatelessWidget {
  final YogaSession session;

  SessionPreviewScreen({required this.session});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Preview: ${session.metadata.title}'),
        backgroundColor: Colors.teal[600],
      ),
      body: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: session.sequence.length,
        itemBuilder: (context, index) {
          final item = session.sequence[index];
          return Card(
            margin: EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        item.type == 'loop' ? Icons.replay : Icons.play_arrow,
                        color: Colors.teal[600],
                      ),
                      SizedBox(width: 8),
                      Text(
                        item.name.replaceAll('_', ' ').toUpperCase(),
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Spacer(),
                      Text('${item.durationSec}s', style: TextStyle(color: Colors.grey[600])),
                    ],
                  ),
                  if (item.type == 'loop')
                    Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text(
                        'Repeats ${item.iterations ?? session.metadata.defaultLoopCount} times',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ),
                  SizedBox(height: 12),
                  ...item.script.map((script) => Padding(
                    padding: EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 20,
                          color: Colors.teal[300],
                        ),
                        SizedBox(width: 12),
                        Expanded(child: Text(script.text)),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.all(16),
        child: ElevatedButton(
          onPressed: () {
            Navigator.pushReplacement(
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
            padding: EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
    );
  }
}