import 'remote_config.dart';

/// How often the plan's money is taken after the trial.
enum PlanPeriod {
  month,
  week;

  /// The word the server uses, and analytics.
  String get code => name;

  static PlanPeriod? fromCode(Object? code) => switch (code) {
        'month' => PlanPeriod.month,
        'week' => PlanPeriod.week,
        _ => null,
      };
}

/// The server's answer to "which plan does this user get?", the `my_plan`
/// RPC. Accounts made before the switch-on, and every answer this version
/// cannot read, are [MyPlan.legacy]: the paywall then shows today's monthly
/// price from `app_config`, exactly as versions before 2026-12-16 do.
class MyPlan {
  const MyPlan.legacy()
      : isOnDemand = false,
        period = PlanPeriod.month,
        trialAmount = 0,
        recurringAmount = 0;

  const MyPlan.onDemand({
    required this.period,
    required this.trialAmount,
    required this.recurringAmount,
  }) : isOnDemand = true;

  /// True only for a complete `on_demand` answer.
  final bool isOnDemand;
  final PlanPeriod period;

  /// Rupees. Zero for [MyPlan.legacy], whose prices come from `app_config`.
  final double trialAmount;
  final double recurringAmount;

  /// `{"scheme":"legacy"|"on_demand","period":"month"|"week",
  /// "trial_amount":n,"recurring_amount":n}`. Anything incomplete or unknown
  /// is legacy: showing today's monthly price is never wrong for an old
  /// account, and for a new one the server then charges monthly too (it
  /// gives weekly only when the checkout says the weekly plan was shown).
  static MyPlan fromJson(Object? json) {
    if (json is! Map || json['scheme'] != 'on_demand') {
      return const MyPlan.legacy();
    }
    final PlanPeriod? period = PlanPeriod.fromCode(json['period']);
    final double? trial = _amount(json['trial_amount']);
    final double? recurring = _amount(json['recurring_amount']);
    if (period == null || trial == null || recurring == null) {
      return const MyPlan.legacy();
    }
    return MyPlan.onDemand(
      period: period,
      trialAmount: trial,
      recurringAmount: recurring,
    );
  }

  static double? _amount(Object? value) {
    final double? amount = switch (value) {
      final num n => n.toDouble(),
      final String s => double.tryParse(s.trim()),
      _ => null,
    };
    return amount != null && amount.isFinite && amount > 0 ? amount : null;
  }
}

/// The one plan the paywall shows (owner's decision D-6, 2026-12-16), and the
/// one the checkout says it showed.
class PaywallPlan {
  const PaywallPlan({
    required this.period,
    required this.trialAmount,
    required this.recurringAmount,
    required this.onDemand,
  });

  /// [plan] when the server gave a complete on-demand answer; otherwise
  /// today's prices from [config], monthly.
  factory PaywallPlan.of(RemoteConfig config, MyPlan plan) => plan.isOnDemand
      ? PaywallPlan(
          period: plan.period,
          trialAmount: plan.trialAmount,
          recurringAmount: plan.recurringAmount,
          onDemand: true,
        )
      : PaywallPlan(
          period: PlanPeriod.month,
          trialAmount: config.trialAmount,
          recurringAmount: config.recurringAmount,
          onDemand: false,
        );

  final PlanPeriod period;
  final double trialAmount;
  final double recurringAmount;

  /// From the server's `on_demand` answer. Only then does the checkout say
  /// what was shown ([PlanShown]); a legacy display says nothing, and the
  /// server takes today's path.
  final bool onDemand;

  String get trialPriceLabel => RemoteConfig.formatRupees(trialAmount);
  String get recurringPriceLabel => RemoteConfig.formatRupees(recurringAmount);

  /// What the checkout sends, or null for a legacy display.
  PlanShown? shown(String language) => onDemand
      ? PlanShown(period: period, amount: recurringAmount, language: language)
      : null;
}

/// Sent with the checkout when the paywall showed an on-demand plan, so the
/// server charges what the user read (`shown_period`, `shown_amount`) and can
/// refuse with `plan_changed` when its own answer has moved since.
class PlanShown {
  const PlanShown({
    required this.period,
    required this.amount,
    required this.language,
  });

  final PlanPeriod period;

  /// The recurring amount on screen, in rupees.
  final double amount;

  /// `AppLanguage.code`.
  final String language;

  Map<String, Object> toJson() => <String, Object>{
        'shown_period': period.code,
        // 499, not 499.0, when whole: what the server compares with.
        'shown_amount':
            amount == amount.roundToDouble() ? amount.round() : amount,
        'language': language,
      };
}
