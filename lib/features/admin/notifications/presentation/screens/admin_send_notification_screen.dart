import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../../core/constants/app_constants.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/services/app_notification_service.dart';
import '../../../../../data/services/firestore_services.dart';

class AdminSendNotificationScreen extends ConsumerStatefulWidget {
  const AdminSendNotificationScreen({super.key});

  @override
  ConsumerState<AdminSendNotificationScreen> createState() =>
      _AdminSendNotificationScreenState();
}

class _AdminSendNotificationScreenState
    extends ConsumerState<AdminSendNotificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController(text: 'Flash Sale Live! ⚡');
  final _bodyController = TextEditingController(
      text: 'Grab up to 50% off on premium electronics and fashion today only.');
  final _targetIdController = TextEditingController();
  String _selectedType = 'promo';
  bool _isSending = false;

  final List<String> _types = ['promo', 'order', 'alert', 'product', 'delivery'];

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _targetIdController.dispose();
    super.dispose();
  }

  void _applyTemplate(String title, String body, String type, [String? targetId]) {
    setState(() {
      _titleController.text = title;
      _bodyController.text = body;
      _selectedType = type;
      _targetIdController.text = targetId ?? '';
    });
  }

  Future<void> _fireLocalTestNotification() async {
    if (!_formKey.currentState!.validate()) return;

    await AppNotificationService.instance.showLocalNotification(
      title: _titleController.text.trim(),
      body: _bodyController.text.trim(),
      payload: jsonEncode({
        'type': _selectedType,
        'targetId': _targetIdController.text.trim(),
      }),
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.secondary,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          content: const Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dynamic Notification fired! Check your status bar.',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  Future<void> _broadcastNotification() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSending = true);

    try {
      final title = _titleController.text.trim();
      final body = _bodyController.text.trim();
      final targetId = _targetIdController.text.trim();

      // 1. Fire on current device immediately
      await AppNotificationService.instance.showLocalNotification(
        title: title,
        body: body,
        payload: jsonEncode({
          'type': _selectedType,
          'targetId': targetId,
        }),
      );

      // 2. Broadcast to users in Firestore
      final usersSnapshot = await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .limit(50)
          .get()
          .timeout(const Duration(seconds: 4));

      final currentUid = FirebaseAuth.instance.currentUser?.uid;
      final targetUids = usersSnapshot.docs.map((d) => d.id).toSet();
      if (currentUid != null && currentUid.isNotEmpty) {
        targetUids.add(currentUid);
      }

      for (final uid in targetUids) {
        await ref.read(notificationServiceProvider).sendNotification(
              userId: uid,
              title: title,
              body: body,
              type: _selectedType,
              targetId: targetId.isNotEmpty ? targetId : null,
            );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.primary,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            content: Row(
              children: [
                const Icon(Icons.send_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Notification broadcasted to ${targetUids.length} customer(s)! 🎉',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Broadcast failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Send Notifications')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Presets Header
              Text(
                'QUICK PRESETS',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 10),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _PresetChip(
                      label: '⚡ Flash Sale 50% Off',
                      onTap: () => _applyTemplate(
                        'Flash Sale Live! ⚡',
                        'Grab up to 50% off on premium electronics and fashion today only.',
                        'promo',
                      ),
                    ),
                    const SizedBox(width: 8),
                    _PresetChip(
                      label: '🚚 Order Shipped Update',
                      onTap: () => _applyTemplate(
                        'Order Shipped! 🚚',
                        'Your package #ORD-9912 is out with BlueDart Courier. Tap to track live.',
                        'order',
                        'ORD-9912',
                      ),
                    ),
                    const SizedBox(width: 8),
                    _PresetChip(
                      label: '🎁 Special Welcome Discount',
                      onTap: () => _applyTemplate(
                        'Welcome to ShopNexa! ✨',
                        'Use code WELCOME10 for an extra 10% off your first checkout order.',
                        'promo',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Title
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Notification Title',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Title is required' : null,
              ),
              const SizedBox(height: 16),

              // Body
              TextFormField(
                controller: _bodyController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Message Body',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 40),
                    child: Icon(Icons.message_rounded),
                  ),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Message is required' : null,
              ),
              const SizedBox(height: 16),

              // Type & Target ID
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedType,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                        prefixIcon: Icon(Icons.category_outlined),
                      ),
                      items: _types
                          .map((t) => DropdownMenuItem(
                                value: t,
                                child: Text(t.toUpperCase(),
                                    style: const TextStyle(fontSize: 13)),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedType = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: _targetIdController,
                      decoration: const InputDecoration(
                        labelText: 'Target ID (Optional)',
                        hintText: 'e.g. orderId',
                        prefixIcon: Icon(Icons.link_rounded),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Action Buttons
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: _isSending ? null : _fireLocalTestNotification,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.notification_add_rounded),
                  label: const Text(
                    'Fire Dynamic Test Notification',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _isSending ? null : _broadcastNotification,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.primary,
                    side: BorderSide(color: theme.colorScheme.primary, width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: _isSending
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.campaign_rounded),
                  label: Text(
                    _isSending ? 'Broadcasting...' : 'Broadcast to All Customers',
                    style:
                        const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PresetChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ActionChip(
      onPressed: onTap,
      label: Text(label, style: const TextStyle(fontSize: 12)),
      backgroundColor: theme.colorScheme.surfaceContainerHighest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: theme.colorScheme.outline.withValues(alpha: 0.3),
        ),
      ),
    );
  }
}
