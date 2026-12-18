/// The house plan as the app holds it: the form, the plan ("naksha"), the
/// building cost ("kharcha") and the day's allowance. All of it is made by the
/// `house-generate` edge function; nothing here works anything out.
///
/// Everything read from the server is read defensively: a field that is
/// missing or of the wrong kind gives null, never a crash on someone's home
/// screen.
library;

enum HouseQuality { basic, standard, premium }

/// What is being built: the whole house, the structure alone, or the
/// finishing alone.
enum HouseScope { full, structure, finishing }

T? _enumByName<T extends Enum>(List<T> values, Object? name) {
  for (final T value in values) {
    if (value.name == name) return value;
  }
  return null;
}

Map<String, Object?>? _object(Object? value) =>
    value is Map ? Map<String, Object?>.from(value) : null;

int? _int(Object? value) => value is num ? value.round() : null;

double? _double(Object? value) => value is num ? value.toDouble() : null;

/// The user's wishes for a plan, as choices (`validateChoices` in the
/// server's `house_v2_choices.ts`). A null field is left to the server's
/// default for the plot. Plans are made by code from these: no AI.
class PlanChoices {
  const PlanChoices([this._values = const <String, Object>{}]);

  final Map<String, Object> _values;

  static const int minBedrooms = 1;
  static const int maxBedrooms = 5;
  static const List<String> toiletOptions = <String>[
    'common',
    'one_attached',
    'all_attached',
  ];
  static const List<String> parkingOptions = <String>[
    'none',
    'bike',
    'car1',
    'car2',
  ];
  static const List<String> facings = <String>['N', 'E', 'S', 'W'];
  static const List<String> flags = <String>[
    'pooja',
    'balcony',
    'study',
    'shop',
    'vastu',
  ];

  int? get bedrooms => _values['bedrooms'] as int?;
  String? get toilets => _values['toilets'] as String?;
  String? get parking => _values['parking'] as String?;
  String? get facing => _values['facing'] as String?;
  bool? flag(String name) => _values[name] as bool?;

  /// These choices with [key] set to [value], or back to the default when
  /// [value] is null.
  PlanChoices withValue(String key, Object? value) {
    final Map<String, Object> next = Map<String, Object>.of(_values);
    if (value == null) {
      next.remove(key);
    } else {
      next[key] = value;
    }
    return PlanChoices(Map<String, Object>.unmodifiable(next));
  }

  bool get isEmpty => _values.isEmpty;

  Map<String, Object?> toJson() => Map<String, Object?>.of(_values);

  /// Only values the server accepts are kept; anything else is the default.
  static PlanChoices fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    if (json == null) return const PlanChoices();
    final Map<String, Object> values = <String, Object>{};
    final int? bedrooms = _int(json['bedrooms']);
    if (bedrooms != null && bedrooms >= minBedrooms && bedrooms <= maxBedrooms) {
      values['bedrooms'] = bedrooms;
    }
    void pick(String key, List<String> allowed) {
      final Object? value = json[key];
      if (value is String && allowed.contains(value)) values[key] = value;
    }

    pick('toilets', toiletOptions);
    pick('parking', parkingOptions);
    pick('facing', facings);
    for (final String name in flags) {
      final Object? value = json[name];
      if (value is bool) values[name] = value;
    }
    return PlanChoices(Map<String, Object>.unmodifiable(values));
  }

  @override
  bool operator ==(Object other) =>
      other is PlanChoices &&
      other._values.length == _values.length &&
      _values.entries.every((MapEntry<String, Object> e) => other._values[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(
        _values.entries.map((MapEntry<String, Object> e) => Object.hash(e.key, e.value)),
      );
}

/// Something the plan could not give: fewer bedrooms than asked, a room that
/// did not fit, a Vastu placement missed. [code] is the server's
/// (`NoteCode` in `house_plan_v2.ts`); [subject] the room or Vastu rule.
class PlanNote {
  const PlanNote({required this.code, this.subject});

  final String code;
  final String? subject;

  static PlanNote? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    final Object? code = json?['code'];
    if (code is! String || code.isEmpty) return null;
    final Object? subject = json!['subject'];
    return PlanNote(code: code, subject: subject is String ? subject : null);
  }
}

/// What a plan was made from: the choices the server used (defaults filled
/// in), which design of them it is, and what it could not give.
class PlanInfo {
  const PlanInfo({
    required this.choices,
    required this.variant,
    required this.variants,
    required this.notes,
  });

  final PlanChoices choices;
  final int variant;
  final int variants;
  final List<PlanNote> notes;

  static PlanInfo? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    if (json == null) return null;
    final Object? notes = json['notes'];
    return PlanInfo(
      choices: PlanChoices.fromJson(json['choices']),
      variant: _int(json['variant']) ?? 0,
      variants: _int(json['variants']) ?? 1,
      notes: notes is List
          ? notes.map(PlanNote.fromJson).whereType<PlanNote>().toList()
          : const <PlanNote>[],
    );
  }
}

/// What the user fills in on the home screen.
class HouseForm {
  const HouseForm({
    required this.pincode,
    required this.widthFt,
    required this.lengthFt,
    required this.upperFloors,
    required this.quality,
    required this.scope,
    this.notes = '',
    this.choices = const PlanChoices(),
  });

  final String pincode;

  /// Along the road, in feet.
  final int widthFt;

  /// From the road to the back wall, in feet.
  final int lengthFt;

  /// Floors above the ground floor: 0 for "G", 3 for "G+3".
  final int upperFloors;
  final HouseQuality quality;
  final HouseScope scope;

  /// Typed wishes from app versions before 2026-12-17; no longer sent or
  /// read (the server makes plans by code from [choices]).
  final String notes;

  /// The user's wishes as choices; sent beside the form, not in it.
  final PlanChoices choices;

  /// How builders name the number of floors.
  String get floorsLabel => upperFloors == 0 ? 'G' : 'G+$upperFloors';

  HouseForm copyWith({int? upperFloors}) => HouseForm(
        pincode: pincode,
        widthFt: widthFt,
        lengthFt: lengthFt,
        upperFloors: upperFloors ?? this.upperFloors,
        quality: quality,
        scope: scope,
        notes: notes,
        choices: choices,
      );

  /// The names the server reads (`validateInputs` in `house_inputs.ts`).
  Map<String, Object?> toJson() => <String, Object?>{
        'pincode': pincode,
        'plot_width_ft': widthFt,
        'plot_length_ft': lengthFt,
        'upper_floors': upperFloors,
        'quality': quality.name,
        'scope': scope.name,
        'notes': notes,
      };

  static HouseForm? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    if (json == null) return null;
    final Object? pincode = json['pincode'];
    final int? widthFt = _int(json['plot_width_ft']);
    final int? lengthFt = _int(json['plot_length_ft']);
    final int? upperFloors = _int(json['upper_floors']);
    final HouseQuality? quality =
        _enumByName(HouseQuality.values, json['quality']);
    final HouseScope? scope = _enumByName(HouseScope.values, json['scope']);
    if (pincode is! String ||
        widthFt == null ||
        lengthFt == null ||
        upperFloors == null ||
        quality == null ||
        scope == null) {
      return null;
    }
    final Object? notes = json['notes'];
    return HouseForm(
      pincode: pincode,
      widthFt: widthFt,
      lengthFt: lengthFt,
      upperFloors: upperFloors,
      quality: quality,
      scope: scope,
      notes: notes is String ? notes : '',
    );
  }
}

/// One room of a plan, in feet. [x] runs along the road, [y] away from it.
class PlanRoom {
  const PlanRoom({
    required this.type,
    required this.x,
    required this.y,
    required this.width,
    required this.depth,
    this.name,
    this.inset = false,
  });

  /// The server's word for the kind of room, such as `master_bedroom`. Kept
  /// as text: a kind added on the server later is still drawn, under its own
  /// word, by an app that does not know it.
  final String type;

  /// The room's own name, for one the kinds do not cover.
  final String? name;
  final double x;
  final double y;
  final double width;
  final double depth;

  /// Boxed into a corner of a bigger room, and drawn over it: an attached
  /// toilet, a pooja corner. Rooms without this cover the plot exactly.
  final bool inset;

  static PlanRoom? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    if (json == null) return null;
    final Object? type = json['type'];
    final double? x = _double(json['x']);
    final double? y = _double(json['y']);
    final double? width = _double(json['w']);
    final double? depth = _double(json['h']);
    if (type is! String ||
        x == null ||
        y == null ||
        width == null ||
        depth == null ||
        width <= 0 ||
        depth <= 0) {
      return null;
    }
    final Object? name = json['name'];
    return PlanRoom(
      type: type,
      name: name is String && name.isNotEmpty ? name : null,
      x: x,
      y: y,
      width: width,
      depth: depth,
      inset: json['inset'] == true,
    );
  }
}

/// A door's opening, in feet. The plan drawing and the 3D model both cut
/// doors this wide; the server says only where a door is.
const double kDoorWidthFt = 3;

/// A door, by the middle of its opening.
class PlanDoor {
  const PlanDoor({
    required this.x,
    required this.y,
    required this.vertical,
    required this.entrance,
  });

  final double x;
  final double y;

  /// True when the wall it is in runs away from the road.
  final bool vertical;

  /// The way in from the road.
  final bool entrance;

  static PlanDoor? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    final double? x = _double(json?['x']);
    final double? y = _double(json?['y']);
    if (json == null || x == null || y == null) return null;
    return PlanDoor(
      x: x,
      y: y,
      vertical: json['vertical'] == true,
      entrance: json['entrance'] == true,
    );
  }
}

class PlanFloor {
  const PlanFloor({
    required this.level,
    required this.rooms,
    required this.doors,
  });

  /// 0 is the ground floor.
  final int level;
  final List<PlanRoom> rooms;
  final List<PlanDoor> doors;

  static PlanFloor? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    final int? level = _int(json?['level']);
    final Object? rooms = json?['rooms'];
    if (json == null || level == null || rooms is! List) return null;
    final List<PlanRoom> read =
        rooms.map(PlanRoom.fromJson).whereType<PlanRoom>().toList();
    if (read.isEmpty) return null;
    final Object? doors = json['doors'];
    return PlanFloor(
      level: level,
      rooms: read,
      doors: doors is List
          ? doors.map(PlanDoor.fromJson).whereType<PlanDoor>().toList()
          : const <PlanDoor>[],
    );
  }
}

/// The floor plan of a house, floor by floor.
class Naksha {
  const Naksha({
    required this.widthFt,
    required this.lengthFt,
    required this.floors,
  });

  final double widthFt;
  final double lengthFt;
  final List<PlanFloor> floors;

  static Naksha? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    final Map<String, Object?>? plot = _object(json?['plot']);
    final double? widthFt = _double(plot?['widthFt']);
    final double? lengthFt = _double(plot?['lengthFt']);
    final Object? floors = json?['floors'];
    if (widthFt == null ||
        lengthFt == null ||
        widthFt <= 0 ||
        lengthFt <= 0 ||
        floors is! List) {
      return null;
    }
    final List<PlanFloor> read =
        floors.map(PlanFloor.fromJson).whereType<PlanFloor>().toList();
    if (read.isEmpty) return null;
    return Naksha(widthFt: widthFt, lengthFt: lengthFt, floors: read);
  }
}

/// One head of the cost, such as cement or labour.
class CostItem {
  const CostItem({
    required this.key,
    required this.amount,
    required this.percent,
  });

  /// The server's word for the head, such as `doors_windows`.
  final String key;

  /// Rupees.
  final int amount;
  final int percent;

  static CostItem? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    final Object? key = json?['key'];
    final int? amount = _int(json?['amount']);
    final int? percent = _int(json?['percent']);
    if (key is! String || amount == null || percent == null) return null;
    return CostItem(key: key, amount: amount, percent: percent);
  }
}

/// The building cost of a house. An estimate from a rate card, never a
/// quotation: every screen that shows it says so.
class Kharcha {
  const Kharcha({
    required this.total,
    required this.low,
    required this.high,
    required this.builtUpSqft,
    required this.storeys,
    required this.ratePerSqft,
    required this.items,
  });

  /// Rupees.
  final int total;

  /// The range a real job can land in.
  final int low;
  final int high;
  final int builtUpSqft;
  final int storeys;
  final int ratePerSqft;
  final List<CostItem> items;

  static Kharcha? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    final int? total = _int(json?['total']);
    final int? low = _int(json?['low']);
    final int? high = _int(json?['high']);
    final int? builtUpSqft = _int(json?['builtUpSqft']);
    final int? storeys = _int(json?['storeys']);
    final int? ratePerSqft = _int(json?['ratePerSqft']);
    final Object? items = json?['items'];
    if (total == null ||
        low == null ||
        high == null ||
        builtUpSqft == null ||
        storeys == null ||
        ratePerSqft == null ||
        items is! List) {
      return null;
    }
    return Kharcha(
      total: total,
      low: low,
      high: high,
      builtUpSqft: builtUpSqft,
      storeys: storeys,
      ratePerSqft: ratePerSqft,
      items: items.map(CostItem.fromJson).whereType<CostItem>().toList(),
    );
  }
}

enum NakshaStatus { processing, ready, failed }

/// One plot the user asked about: the form, and the plan and cost made for it.
class HouseSession {
  const HouseSession({
    required this.id,
    required this.form,
    required this.createdAt,
    required this.updatedAt,
    this.nakshaStatus,
    this.naksha,
    this.madeByAi = false,
    this.kharcha,
    this.plan,
  });

  final String id;
  final HouseForm form;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Null when no plan was ever asked for (a cost alone).
  final NakshaStatus? nakshaStatus;
  final Naksha? naksha;

  /// The rooms were chosen from what the user wrote, not by the built-in
  /// rules.
  final bool madeByAi;
  final Kharcha? kharcha;

  /// The choices, design number and notes of the plan; null for a plot
  /// without one, or one made before 2026-12-17.
  final PlanInfo? plan;

  /// A plan the server was cut off while making stays "being made" for ever.
  /// After this long it is shown as failed.
  static const Duration _makingTimeout = Duration(minutes: 3);

  /// [nakshaStatus] as it should be shown at [now].
  NakshaStatus? nakshaStateAt(DateTime now) {
    if (nakshaStatus == NakshaStatus.processing &&
        now.difference(updatedAt) > _makingTimeout) {
      return NakshaStatus.failed;
    }
    return nakshaStatus;
  }

  static HouseSession? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    if (json == null) return null;
    final Object? id = json['id'];
    final HouseForm? form = HouseForm.fromJson(json['inputs']);
    final Object? created = json['created_at'];
    final DateTime? createdAt =
        created is String ? DateTime.tryParse(created) : null;
    if (id is! String || id.isEmpty || form == null || createdAt == null) {
      return null;
    }
    final Object? updated = json['updated_at'];
    final DateTime? updatedAt =
        updated is String ? DateTime.tryParse(updated) : null;
    return HouseSession(
      id: id,
      form: form,
      createdAt: createdAt.toUtc(),
      updatedAt: (updatedAt ?? createdAt).toUtc(),
      nakshaStatus: switch (json['naksha_status']) {
        'PROCESSING' => NakshaStatus.processing,
        'READY' => NakshaStatus.ready,
        'FAILED' => NakshaStatus.failed,
        _ => null,
      },
      naksha: Naksha.fromJson(json['naksha']),
      madeByAi: json['naksha_source'] == 'ai',
      kharcha: Kharcha.fromJson(json['kharcha']),
      plan: PlanInfo.fromJson(json['plan']),
    );
  }
}

/// How many plans the user may still make today.
class HouseQuota {
  const HouseQuota({
    required this.limit,
    required this.used,
    required this.remaining,
  });

  final int limit;
  final int used;
  final int remaining;

  static HouseQuota? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    final int? limit = _int(json?['limit']);
    final int? used = _int(json?['used']);
    final int? remaining = _int(json?['remaining']);
    if (limit == null || used == null || remaining == null) return null;
    return HouseQuota(limit: limit, used: used, remaining: remaining);
  }
}

/// What the server answers when it has made or changed something.
class HouseResult {
  const HouseResult({
    required this.session,
    required this.quota,
    this.notesApplied,
  });

  final HouseSession session;
  final HouseQuota quota;

  /// Whether what the user wrote on the form was acted on. Null when they
  /// wrote nothing; false when the plan came from the built-in rules instead.
  final bool? notesApplied;

  static HouseResult? fromJson(Object? source) {
    final Map<String, Object?>? json = _object(source);
    final HouseSession? session = HouseSession.fromJson(json?['session']);
    final HouseQuota? quota = HouseQuota.fromJson(json?['quota']);
    if (json == null || session == null || quota == null) return null;
    final Object? applied = json['notes_applied'];
    return HouseResult(
      session: session,
      quota: quota,
      notesApplied: applied is bool ? applied : null,
    );
  }
}

enum HouseError {
  /// The day's plans are used up (or, for cost sheets, far too many were
  /// asked for).
  dailyLimit,

  /// A field of the form was refused; [HouseFailure.field] names it.
  invalidInput,

  /// Changes cannot be made at the moment (no AI is set up).
  changesUnavailable,

  /// The change could not be made for now. The plan was given back.
  changesFailed,

  /// The change was understood as nothing that can be drawn. The plan was
  /// used up: this is the one the user can cause by what they write.
  changesNotApplied,

  /// There is no live subscription: it ended while the app was open.
  subscriptionRequired,

  /// The plan or the cost could not be made.
  failed,
}

/// A refusal by the house function itself. A lost connection or an ended
/// sign-in is a `BackendFailure`, as everywhere else.
class HouseFailure implements Exception {
  const HouseFailure(this.kind, {this.field, this.quota, this.session});

  final HouseError kind;

  /// The form's own name for the field that was refused.
  final String? field;

  /// What is left today, when the server said.
  final HouseQuota? quota;

  /// The plot as it stands after a change that was not made.
  final HouseSession? session;

  static const Map<String, HouseError> _kinds = <String, HouseError>{
    'daily_limit': HouseError.dailyLimit,
    'too_many': HouseError.dailyLimit,
    'invalid_input': HouseError.invalidInput,
    'changes_unavailable': HouseError.changesUnavailable,
    'changes_failed': HouseError.changesFailed,
    'changes_not_applied': HouseError.changesNotApplied,
    'subscription_required': HouseError.subscriptionRequired,
    'generate_failed': HouseError.failed,
    'rates_unavailable': HouseError.failed,
    'no_plan': HouseError.failed,
    'not_found': HouseError.failed,
  };

  /// The refusal in an error reply of the function; null when the reply is
  /// not one of its own (a gateway error, a signed-out token).
  static HouseFailure? fromReply(Object? details) {
    final Map<String, Object?>? json = _object(details);
    final HouseError? kind = _kinds[json?['error']];
    if (json == null || kind == null) return null;
    final Object? field = json['field'];
    return HouseFailure(
      kind,
      field: field is String ? field : null,
      quota: HouseQuota.fromJson(json['quota']),
      session: HouseSession.fromJson(json['session']),
    );
  }

  @override
  String toString() => 'HouseFailure(${kind.name})';
}
