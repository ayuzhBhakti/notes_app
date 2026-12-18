import 'house_models.dart';

/// Stands in for the `house-generate` function in a test-mode build (one made
/// with no Supabase project), so the house screens can be opened and the
/// end-to-end flows run with no server, no key and no cost.
///
/// Nothing here is the real thing: the plan is one fixed arrangement stretched
/// to the plot, and the cost uses sample rates. The real rules are on the
/// server (`supabase/functions/_shared/house_*.ts`) and are not copied here on
/// purpose: two copies would drift apart.
class HouseSampleBook {
  final List<HouseSession> _sessions = <HouseSession>[];
  int _used = 0;
  int _nextId = 1;

  static const int _dailyLimit = 3;

  /// Sample rates, rupees per square foot. Not the owner's rate card.
  static const Map<HouseQuality, int> _sampleRates = <HouseQuality, int>{
    HouseQuality.basic: 1500,
    HouseQuality.standard: 1900,
    HouseQuality.premium: 2600,
  };
  static const Map<HouseScope, double> _scopeShare = <HouseScope, double>{
    HouseScope.full: 1,
    HouseScope.structure: 0.55,
    HouseScope.finishing: 0.45,
  };
  static const List<(String, int)> _heads = <(String, int)>[
    ('cement', 20),
    ('steel', 20),
    ('labour', 30),
    ('flooring', 15),
    ('paint', 15),
  ];

  HouseQuota get quota => HouseQuota(
        limit: _dailyLimit,
        used: _used,
        remaining: _dailyLimit - _used,
      );

  /// Starts again with nothing made, as for another person signing in.
  void forget() {
    _sessions.clear();
    _used = 0;
  }

  /// Newest first, as the server lists them.
  List<HouseSession> get sessions => _sessions.reversed.toList();

  /// Designs a sample plot pretends to have, for "another design".
  static const int _sampleVariants = 3;

  HouseResult makeNaksha({
    String? sessionId,
    HouseForm? form,
    PlanChoices? choices,
  }) {
    final HouseSession? current = sessionId == null ? null : _find(sessionId);
    final HouseForm of = current?.form ?? form!;
    _takeOne();
    final HouseSession session = _save(
      HouseSession(
        id: current?.id ?? 'sample-${_nextId++}',
        form: of,
        createdAt: current?.createdAt ?? DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
        nakshaStatus: NakshaStatus.ready,
        naksha: _plan(of),
        kharcha: current?.kharcha,
        plan: PlanInfo(
          choices: choices ?? of.choices,
          variant: 0,
          variants: _sampleVariants,
          notes: const <PlanNote>[],
        ),
      ),
    );
    return HouseResult(session: session, quota: quota);
  }

  /// New [choices], or the next design ("another design") when null. The
  /// sample's drawing stays the same: this is test mode, not the planner.
  HouseResult changeNaksha(String sessionId, {PlanChoices? choices}) {
    final HouseSession current = _find(sessionId);
    _takeOne();
    final PlanInfo? before = current.plan;
    final HouseSession session = _save(
      HouseSession(
        id: current.id,
        form: current.form,
        createdAt: current.createdAt,
        updatedAt: DateTime.now().toUtc(),
        nakshaStatus: NakshaStatus.ready,
        naksha: _plan(current.form),
        kharcha: current.kharcha,
        plan: PlanInfo(
          choices: choices ?? before?.choices ?? current.form.choices,
          variant: choices != null ? 0 : ((before?.variant ?? 0) + 1) % _sampleVariants,
          variants: _sampleVariants,
          notes: const <PlanNote>[],
        ),
      ),
    );
    return HouseResult(session: session, quota: quota);
  }

  HouseResult makeKharcha({String? sessionId, HouseForm? form}) {
    final HouseSession? current = sessionId == null ? null : _find(sessionId);
    final HouseForm of = current?.form ?? form!;
    final HouseSession session = _save(
      HouseSession(
        id: current?.id ?? 'sample-${_nextId++}',
        form: of,
        createdAt: current?.createdAt ?? DateTime.now().toUtc(),
        updatedAt: DateTime.now().toUtc(),
        nakshaStatus: current?.nakshaStatus,
        naksha: current?.naksha,
        madeByAi: current?.madeByAi ?? false,
        kharcha: _cost(of),
      ),
    );
    return HouseResult(session: session, quota: quota);
  }

  void _takeOne() {
    if (_used >= _dailyLimit) {
      throw HouseFailure(HouseError.dailyLimit, quota: quota);
    }
    _used += 1;
  }

  HouseSession _find(String id) => _sessions.firstWhere(
        (HouseSession s) => s.id == id,
        orElse: () => throw const HouseFailure(HouseError.failed),
      );

  HouseSession _save(HouseSession session) {
    _sessions
      ..removeWhere((HouseSession s) => s.id == session.id)
      ..add(session);
    return session;
  }

  /// One arrangement for every plot: two rooms across, three rows deep, and
  /// a toilet boxed into the last bedroom.
  static Naksha _plan(HouseForm form) {
    final double w = form.widthFt.toDouble();
    final double l = form.lengthFt.toDouble();
    PlanFloor floor(int level) {
      final bool ground = level == 0;
      final double toiletW = (w * 0.2).clamp(3, 5).toDouble();
      final double toiletD = (l * 0.15).clamp(3, 7).toDouble();
      return PlanFloor(
        level: level,
        rooms: <PlanRoom>[
          PlanRoom(
            type: ground ? 'parking' : 'balcony',
            x: 0,
            y: 0,
            width: w * 0.45,
            depth: l * 0.25,
          ),
          PlanRoom(
            type: ground ? 'living' : 'lounge',
            x: w * 0.45,
            y: 0,
            width: w * 0.55,
            depth: l * 0.25,
          ),
          PlanRoom(
            type: ground ? 'dining' : 'bedroom',
            x: 0,
            y: l * 0.25,
            width: w * 0.5,
            depth: l * 0.3,
          ),
          PlanRoom(
            type: ground ? 'kitchen' : 'study',
            x: w * 0.5,
            y: l * 0.25,
            width: w * 0.5,
            depth: l * 0.3,
          ),
          PlanRoom(
            type: 'master_bedroom',
            x: 0,
            y: l * 0.55,
            width: w * 0.5,
            depth: l * 0.45,
          ),
          PlanRoom(
            type: 'bedroom',
            x: w * 0.5,
            y: l * 0.55,
            width: w * 0.5,
            depth: l * 0.45,
          ),
          PlanRoom(
            type: 'toilet',
            x: w - toiletW,
            y: l - toiletD,
            width: toiletW,
            depth: toiletD,
            inset: true,
          ),
        ],
        doors: <PlanDoor>[
          if (ground)
            PlanDoor(x: w * 0.725, y: 0, vertical: false, entrance: true),
          PlanDoor(x: w * 0.45, y: l * 0.125, vertical: true, entrance: false),
          PlanDoor(x: w * 0.75, y: l * 0.25, vertical: false, entrance: false),
          PlanDoor(x: w * 0.5, y: l * 0.4, vertical: true, entrance: false),
          PlanDoor(x: w * 0.25, y: l * 0.55, vertical: false, entrance: false),
          PlanDoor(x: w * 0.7, y: l * 0.55, vertical: false, entrance: false),
          PlanDoor(
            x: w - toiletW / 2,
            y: l - toiletD,
            vertical: false,
            entrance: false,
          ),
        ],
      );
    }

    return Naksha(
      widthFt: w,
      lengthFt: l,
      floors: <PlanFloor>[
        for (int level = 0; level <= form.upperFloors; level++) floor(level),
      ],
    );
  }

  static Kharcha _cost(HouseForm form) {
    final int storeys = form.upperFloors + 1;
    final int area = form.widthFt * form.lengthFt * storeys;
    final int rate =
        (_sampleRates[form.quality]! * _scopeShare[form.scope]!).round();
    final int total = (area * rate / 1000).round() * 1000;
    return Kharcha(
      total: total,
      low: (total * 0.9 / 1000).round() * 1000,
      high: (total * 1.1 / 1000).round() * 1000,
      builtUpSqft: area,
      storeys: storeys,
      ratePerSqft: rate,
      items: <CostItem>[
        for (final (String key, int percent) in _heads)
          CostItem(key: key, amount: total * percent ~/ 100, percent: percent),
      ],
    );
  }
}
