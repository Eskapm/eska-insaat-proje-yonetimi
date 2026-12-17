import 'package:flutter/material.dart';

/// Henüz tam olarak uygulanmamış modüller için yer tutucu ekran.
/// Sol menüde mevcut, ancak detaylı liste/form ekranları ileride eklenecek.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.construction_rounded, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              '$title modülü yakında',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}
