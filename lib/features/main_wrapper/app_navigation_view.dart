import 'package:padizdoctor/core/services/session.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:padizdoctor/features/main_wrapper/app_scaffold.dart';
import 'package:padizdoctor/features/auth/services/auth_service.dart';

import '../../core/services/reminders.dart';
import '../../core/widgets/update_notice.dart';
import '../../model/model.dart';
import '../homepage/services/homepage_service.dart';
import '../settings/services/settings_controller.dart';

class MainNavigationView extends StatefulWidget {
  const MainNavigationView({super.key, required this.controller});
  final SettingsController controller;
  @override
  State<MainNavigationView> createState() => _MainNavigationViewState();
}

class _MainNavigationViewState extends State<MainNavigationView> {
  final service = HomepageService();
  final auth = AuthService.instance;
  final FirebaseAuth googleAuth = FirebaseAuth.instance;
  var selectedIndex = 0;
  StreamSubscription<DocumentSnapshot>? _userSub;
  Map<String, dynamic>? _userData;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) offerUpdate(context);
    });
    Reminders.instance.onTap = _openReminder;
    Reminders.instance.takeLaunchScan().then((id) {
      if (id != null) _openReminder(id);
    });
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _userData = {'user_id': guestUserId, 'fullName': 'Guest'};
      _loading = false;
      return;
    }
    final uid = user.uid;
    // Without internet the profile may not load, so start with what sign-in
    // already knows.
    final known = <String, dynamic>{
      'fullName': user.displayName,
      'email': user.email,
    };
    _userData = {...known, 'user_id': uid};
    _loading = false;

    _userSub = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((doc) {
      if (!mounted) return;

      setState(() {
        _userData = {
          ...known,
          ...?doc.data(),
          'user_id': doc.id,
        };
        _loading = false;
      });
    }, onError: (error) {
      // Silently handle permission errors during sign-out
      _userSub?.cancel();
    });
  }

  void _openReminder(String scanId) {
    if (!mounted) return;
    Navigator.of(context).pushNamed(
      AppRoutes.analysisResult,
      arguments: AnalysisResultsArgs(
          recordId: scanId, imageId: scanId, userId: currentUserId),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _userData == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return AppScaffold(
      controller: widget.controller,
      user: _userData!,
    );
  }

  @override
  void dispose() {
    if (Reminders.instance.onTap == _openReminder) {
      Reminders.instance.onTap = null;
    }
    _userSub?.cancel();
    super.dispose();
  }
}
