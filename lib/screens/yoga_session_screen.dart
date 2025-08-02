

import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yoga/models.dart';

class YogaSessionScreen extends StatefulWidget {
  final YogaSession session;

  YogaSessionScreen({required this.session});

  @override
  _YogaSessionScreenState createState() => _YogaSessionScreenState();
}

class _YogaSessionScreenState extends State<YogaSessionScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final AudioPlayer _backgroundPlayer = AudioPlayer();
  
  Timer? _timer;
  Timer? _scriptTimer;
  
  int _currentSequenceIndex = 0;
  int _currentLoopIteration = 0;
  int _elapsedSeconds = 0;
  int _totalSessionSeconds = 0;
  
  bool _isPlaying = false;
  bool _isPaused = false;
  
  String _currentImageRef = '';
  String _currentText = '';
  
  @override
  void initState() {
    super.initState();
    _calculateTotalDuration();
    _startBackgroundMusic();
    _startSession();
  }

  void _calculateTotalDuration() {
    _totalSessionSeconds = widget.session.sequence.fold<int>(0, (sum, item) {
      if (item.type == 'loop' && item.iterations != null) {
        return sum + (item.durationSec * item.iterations!);
      } else if (item.type == 'loop') {
        return sum + (item.durationSec * widget.session.metadata.defaultLoopCount);
      }
      return sum + item.durationSec;
    });
  }

  Future<void> _startBackgroundMusic() async {
    try {
      await _backgroundPlayer.setSource(AssetSource('audio/background_ambient.mp3'));
      await _backgroundPlayer.setReleaseMode(ReleaseMode.loop);
      await _backgroundPlayer.setVolume(0.3);
      await _backgroundPlayer.resume();
    } catch (e) {
      print('Background music not available: $e');
    }
  }

  void _startSession() {
    setState(() {
      _isPlaying = true;
      _currentSequenceIndex = 0;
      _currentLoopIteration = 0;
      _elapsedSeconds = 0;
    });
    
    _playCurrentSequence();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_isPlaying && !_isPaused) {
        setState(() {
          _elapsedSeconds++;
        });
        _updateCurrentScript();
      }
    });
  }

  Future<void> _playCurrentSequence() async {
    if (_currentSequenceIndex >= widget.session.sequence.length) {
      _completeSession();
      return;
    }

    final currentItem = widget.session.sequence[_currentSequenceIndex];
    
    try {
      final audioFile = widget.session.assets.audio[currentItem.audioRef];
      if (audioFile != null) {
        await _audioPlayer.setSource(AssetSource('audio/$audioFile'));
        await _audioPlayer.resume();
      }
    } catch (e) {
      print('Audio not available: $e');
    }

    if (currentItem.script.isNotEmpty) {
      setState(() {
        _currentImageRef = currentItem.script.first.imageRef;
        _currentText = currentItem.script.first.text;
      });
    }

    int duration = currentItem.durationSec;
    if (currentItem.type == 'loop') {
      final iterations = currentItem.iterations ?? widget.session.metadata.defaultLoopCount;
      if (_currentLoopIteration < iterations - 1) {
        Timer(Duration(seconds: duration), () {
          if (_isPlaying) {
            setState(() {
              _currentLoopIteration++;
            });
            _playCurrentSequence();
          }
        });
        return;
      } else {
        _currentLoopIteration = 0;
      }
    }

    Timer(Duration(seconds: duration), () {
      if (_isPlaying) {
        setState(() {
          _currentSequenceIndex++;
        });
        _playCurrentSequence();
      }
    });
  }

  void _updateCurrentScript() {
    if (_currentSequenceIndex >= widget.session.sequence.length) return;

  final currentItem = widget.session.sequence[_currentSequenceIndex];
  final sequenceStartTime = _getSequenceStartTime(_currentSequenceIndex);
  int relativeTime = _elapsedSeconds - sequenceStartTime;

  if (currentItem.type == 'loop') {
    relativeTime = relativeTime % currentItem.durationSec;
  }

  for (final script in currentItem.script) {
    if (relativeTime >= script.startSec && relativeTime < script.endSec) {
      if (_currentText != script.text) {
        setState(() {
          _currentText = script.text;
          _currentImageRef = script.imageRef;
        });
      }
      break;
    }
  }
  }

  int _getSequenceStartTime(int sequenceIndex) {
    int startTime = 0;
    for (int i = 0; i < sequenceIndex; i++) {
      final item = widget.session.sequence[i];
      if (item.type == 'loop') {
        final iterations = item.iterations ?? widget.session.metadata.defaultLoopCount;
        startTime += item.durationSec * iterations;
      } else {
        startTime += item.durationSec;
      }
    }
    return startTime;
  }

  void _togglePlayPause() {
    setState(() {
      _isPaused = !_isPaused;
    });

    if (_isPaused) {
      _audioPlayer.pause();
    } else {
      _audioPlayer.resume();
    }
  }

  Future<void> _completeSession() async {
    setState(() {
      _isPlaying = false;
    });

    _timer?.cancel();
    _scriptTimer?.cancel();
    await _audioPlayer.stop();
    await _backgroundPlayer.stop();

    final prefs = await SharedPreferences.getInstance();
    final totalSessions = (prefs.getInt('total_sessions') ?? 0) + 1;
    await prefs.setInt('total_sessions', totalSessions);

    final lastSessionDate = prefs.getString('last_session_date');
    final today = DateTime.now().toIso8601String().split('T')[0];
    
    if (lastSessionDate == null) {
      await prefs.setInt('current_streak', 1);
    } else {
      final lastDate = DateTime.parse(lastSessionDate);
      final currentDate = DateTime.parse(today);
      final difference = currentDate.difference(lastDate).inDays;
      
      if (difference == 1) {
        final currentStreak = (prefs.getInt('current_streak') ?? 0) + 1;
        await prefs.setInt('current_streak', currentStreak);
      } else if (difference > 1) {
        await prefs.setInt('current_streak', 1);
      }
    }
    
    await prefs.setString('last_session_date', today);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('Session Complete!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, color: Colors.teal, size: 60),
            SizedBox(height: 16),
            Text('Great job completing your yoga session!'),
            SizedBox(height: 8),
            Text('Duration: ${(_elapsedSeconds / 60).ceil()} minutes'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scriptTimer?.cancel();
    _audioPlayer.dispose();
    _backgroundPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = _totalSessionSeconds > 0 ? _elapsedSeconds / _totalSessionSeconds : 0.0;
    
    return Scaffold(
      backgroundColor: Colors.grey[900],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: Colors.white),
          onPressed: () => _showExitDialog(),
        ),
        title: Text(
          widget.session.metadata.title,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w300),
        ),
      ),
      body: Column(
        children: [
          // Progress bar
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              children: [
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey[700],
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.teal),
                ),
                SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${(_elapsedSeconds ~/ 60)}:${(_elapsedSeconds % 60).toString().padLeft(2, '0')}',
                      style: TextStyle(color: Colors.white70),
                    ),
                    Text(
                      '${(_totalSessionSeconds ~/ 60)}:${(_totalSessionSeconds % 60).toString().padLeft(2, '0')}',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          // Main content
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  // Pose image
                  Expanded(
                    flex: 3,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.grey[800],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: _currentImageRef.isNotEmpty
                            ?  Image.asset('assets/images/${widget.session.assets.images[_currentImageRef]}',
                                fit: BoxFit.contain,)
                            : Icon(
                                Icons.self_improvement,
                                size: 120,
                                color: Colors.teal[300],
                              ),
                      ),
                    ),
                  ),
                  
                  SizedBox(height: 20),
                  
                  // Instruction text
                  Flexible(
                    flex: 1,
                    fit: FlexFit.loose,
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey[800],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child:SingleChildScrollView(
                          child: Text(
                          _currentText,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        )
                        
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Controls
          Container(
            padding: EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: _togglePlayPause,
                  icon: Icon(
                    _isPaused ? Icons.play_arrow : Icons.pause,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  

  void _showExitDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Exit Session?'),
        content: Text('Are you sure you want to exit your current session?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Continue'),
          ),
          TextButton(
            onPressed: () {
              _timer?.cancel();
              _audioPlayer.stop();
              _backgroundPlayer.stop();
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: Text('Exit'),
          ),
        ],
      ),
    );
  }
}