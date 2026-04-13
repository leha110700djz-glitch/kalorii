import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_storage.dart';
import '../../../core/services/api_client.dart';

class SubscriptionState {
  final bool isPremium;
  final int freeScansPerDay;
  final int usedScansToday;
  final DateTime usedScansDate;
  final DateTime? trialStartDate;
  final DateTime? trialEndDate;
  final bool hasPaidSubscription;

  const SubscriptionState({
    required this.isPremium,
    required this.freeScansPerDay,
    required this.usedScansToday,
    required this.usedScansDate,
    this.trialStartDate,
    this.trialEndDate,
    this.hasPaidSubscription = false,
  });

  bool get isTrialActive {
    if (trialEndDate == null) return false;
    return DateTime.now().isBefore(trialEndDate!);
  }

  int get trialDaysRemaining {
    if (trialEndDate == null) return 0;
    final diff = trialEndDate!.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff;
  }

  SubscriptionState copyWith({
    bool? isPremium,
    int? freeScansPerDay,
    int? usedScansToday,
    DateTime? usedScansDate,
    DateTime? trialStartDate,
    DateTime? trialEndDate,
    bool? hasPaidSubscription,
  }) {
    return SubscriptionState(
      isPremium: isPremium ?? this.isPremium,
      freeScansPerDay: freeScansPerDay ?? this.freeScansPerDay,
      usedScansToday: usedScansToday ?? this.usedScansToday,
      usedScansDate: usedScansDate ?? this.usedScansDate,
      trialStartDate: trialStartDate ?? this.trialStartDate,
      trialEndDate: trialEndDate ?? this.trialEndDate,
      hasPaidSubscription: hasPaidSubscription ?? this.hasPaidSubscription,
    );
  }
}

class SubscriptionNotifier extends StateNotifier<SubscriptionState> {
  SubscriptionNotifier()
      : super(
          SubscriptionState(
            isPremium: false,
            freeScansPerDay: 5,
            usedScansToday: LocalStorage.getSetting('scans_used_today', defaultValue: 0) as int,
            usedScansDate: DateTime.tryParse(
                  (LocalStorage.getSetting('scans_used_date', defaultValue: '') as String?) ?? '',
                ) ??
                DateTime.now(),
          ),
        ) {
    Future.microtask(_initTrial);
  }

  Future<void> _initTrial() async {
    await _normalizeDay();

    // Initialize 30-day trial on first launch
    DateTime? trialStart = LocalStorage.getTrialStartDate();
    if (trialStart == null) {
      trialStart = DateTime.now();
      await LocalStorage.setTrialStartDate(trialStart);
    }
    final trialEnd = trialStart.add(const Duration(days: 30));

    final paidExpires = LocalStorage.getPaidSubExpires();
    final hasPaid = paidExpires != null && DateTime.now().isBefore(paidExpires);
    final storedPremium = LocalStorage.isPremium();

    final isTrialActive = DateTime.now().isBefore(trialEnd);
    final effectivePremium = isTrialActive || hasPaid || storedPremium;

    state = state.copyWith(
      trialStartDate: trialStart,
      trialEndDate: trialEnd,
      hasPaidSubscription: hasPaid,
      isPremium: effectivePremium,
    );
  }

  Future<void> _normalizeDay() async {
    final todayKey = DateTime.now();
    final d0 = DateTime(state.usedScansDate.year, state.usedScansDate.month, state.usedScansDate.day);
    final d1 = DateTime(todayKey.year, todayKey.month, todayKey.day);
    if (d0 != d1) {
      state = state.copyWith(usedScansToday: 0, usedScansDate: d1);
      await LocalStorage.setSetting('scans_used_today', 0);
      await LocalStorage.setSetting('scans_used_date', d1.toIso8601String());
    }
  }

  Future<void> activatePremium() async {
    await LocalStorage.setPremium(true);
    state = state.copyWith(isPremium: true, hasPaidSubscription: true);
  }

  Future<void> deactivatePremium() async {
    await LocalStorage.setPremium(false);
    state = state.copyWith(isPremium: false, hasPaidSubscription: false);
  }

  Future<bool> tryConsumeScan() async {
    await _normalizeDay();
    if (state.isTrialActive || state.hasPaidSubscription || state.isPremium) return true;
    if (state.usedScansToday >= state.freeScansPerDay) return false;

    final next = state.usedScansToday + 1;
    state = state.copyWith(usedScansToday: next);
    await LocalStorage.setSetting('scans_used_today', next);
    await LocalStorage.setSetting('scans_used_date', state.usedScansDate.toIso8601String());
    return true;
  }

  Future<void> refreshFromBackend() async {
    try {
      final status = await ApiClient.getJson('/subscription/status');
      final isActive = status['is_active'] == true;
      if (isActive && !state.isPremium) {
        await activatePremium();
      }
    } catch (_) {}
  }
}

final subscriptionProvider = StateNotifierProvider<SubscriptionNotifier, SubscriptionState>((ref) {
  return SubscriptionNotifier();
});
