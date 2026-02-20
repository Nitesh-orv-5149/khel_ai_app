import 'package:flutter/material.dart';
import 'package:khel_app/pages/recorded.dart';
import 'pages/live.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Video Streamer',
      theme: ThemeData(primarySwatch: Colors.blue),
      debugShowCheckedModeBanner: false,
      // Define our routes here
      initialRoute: '/',
      routes: {
        '/': (context) => const HomePage(),
        '/live': (context) => const LivePage(),
        '/recorded': (context) => const RecordedPage(),
      },
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Khel Ai for motion detecting'),
        centerTitle: true,
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Select a Streaming Mode',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 40),
            
            // Live Video Button
            ElevatedButton.icon(
              icon: const Icon(Icons.live_tv),
              label: const Text('Go Live'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(200, 50),
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pushNamed(context, '/live'),
            ),
            
            const SizedBox(height: 20),
            
            // Recorded Video Button
            ElevatedButton.icon(
              icon: const Icon(Icons.video_library),
              label: const Text('Recorded Videos'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(200, 50),
              ),
              onPressed: () => Navigator.pushNamed(context, '/recorded'),
            ),
          ],
        ),
      ),
    );
  }
}