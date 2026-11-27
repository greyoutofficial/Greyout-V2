import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../models/search_request_model.dart';
import '../../services/session_manager.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Sent connection requests screen
class SentRequestsScreen extends StatefulWidget {
  const SentRequestsScreen({super.key});

  @override
  State<SentRequestsScreen> createState() => _SentRequestsScreenState();
}

class _SentRequestsScreenState extends State<SentRequestsScreen> {
  final _sessionManager = SessionManager();
  StreamSubscription? _sub;
  List<SearchRequestModel> _requests = [];

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    _sub = _sessionManager.watchSentRequests(uid).listen((list) {
      if (mounted) setState(() => _requests = list);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Color _statusColor(String? status) {
    switch (status) {
      case 'accepted':
        return AppColors.success;
      case 'rejected':
        return AppColors.error;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sent Requests'),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_rounded, size: 20),
        ),
      ),
      body: _requests.isEmpty
          ? Center(
              child: Text('No sent requests',
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppColors.textSecondary)),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _requests.length,
              itemBuilder: (context, index) {
                final req = _requests[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(14),
                    border:
                        Border.all(color: AppColors.border, width: 0.5),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              req.receiverAnonymousName ?? 'Anonymous',
                              style: AppTextStyles.labelLarge,
                            ),
                            Text(
                              '${req.fragmentType ?? ''} • ${req.category ?? ''}',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _statusColor(req.requestStatus)
                              .withAlpha(30),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          (req.requestStatus ?? 'pending').toUpperCase(),
                          style: AppTextStyles.caption.copyWith(
                            color: _statusColor(req.requestStatus),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      // If accepted, show chat button
                      if (req.requestStatus == 'accepted' &&
                          req.sessionId != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: () =>
                              context.push('/chat/${req.sessionId}'),
                          icon: Icon(Icons.chat_bubble_rounded,
                              color: AppColors.primary, size: 20),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
    );
  }
}
