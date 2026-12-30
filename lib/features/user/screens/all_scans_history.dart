import 'package:padizdoctor/core/services/session.dart';
import 'package:flutter/material.dart';
import 'package:padizdoctor/core/widgets/Recent_Scans_List.dart';

class AllScansHistoryScreen extends StatelessWidget {
  const AllScansHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Scans'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: RecentScansList(userId: currentUserId), // No limit
      ),
    );
  }
}
