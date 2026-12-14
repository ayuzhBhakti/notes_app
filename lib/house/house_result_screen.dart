import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../providers.dart';
import 'house_models.dart';
import 'house_providers.dart';
import 'house_strings.dart';
import 'naksha_view.dart';

/// Hands a plan (as a picture) or a cost (as words) to the phone's share
/// sheet. A provider so tests can see what would have been shared.
typedef HouseShare = Future<void> Function({
  required String text,
  Uint8List? png,
});

final Provider<HouseShare> houseShareProvider = Provider<HouseShare>(
  (Ref ref) => ({required String text, Uint8List? png}) async {
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        files: png == null
            ? null
            : <XFile>[
                XFile.fromData(png, mimeType: 'image/png', name: 'naksha.png'),
              ],
        fileNameOverrides: png == null ? null : <String>['naksha.png'],
      ),
    );
  },
);

enum HouseTaskKind { naksha, kharcha }

/// Runs [task] behind a "being made" screen. Returns its result, or null
/// after telling the user what went wrong.
Future<HouseResult?> runHouseTask(
  BuildContext context,
  WidgetRef ref, {
  required HouseTaskKind kind,
  required Future<HouseResult> Function() task,
}) async {
  final HouseStrings strings = ref.read(houseStringsProvider);
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final Object? outcome = await Navigator.of(context).push<Object>(
    MaterialPageRoute<Object>(
      builder: (BuildContext _) => _HouseTaskScreen(kind: kind, task: task),
    ),
  );
  if (outcome is HouseResult) return outcome;
  // Null when the route was removed under it (the sign-in ended): the
  // mobile-number screen is already showing and says why.
  if (outcome != null) {
    messenger.showSnackBar(
      SnackBar(content: Text(houseErrorText(strings, outcome))),
    );
  }
  return null;
}

/// What shows while the server works: a title, the steps one after another,
/// and a request to keep the screen open.
class _HouseTaskScreen extends ConsumerStatefulWidget {
  const _HouseTaskScreen({required this.kind, required this.task});

  final HouseTaskKind kind;
  final Future<HouseResult> Function() task;

  @override
  ConsumerState<_HouseTaskScreen> createState() => _HouseTaskScreenState();
}

class _HouseTaskScreenState extends ConsumerState<_HouseTaskScreen> {
  /// How long each step is shown as the one being done. They are for the
  /// user's patience, not a report of what the server is doing.
  static const Duration _stepEvery = Duration(seconds: 2);

  Timer? _timer;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(_stepEvery, (Timer _) {
      if (mounted) setState(() => _step += 1);
    });
    unawaited(_run());
  }

  Future<void> _run() async {
    Object outcome;
    try {
      outcome = await widget.task();
    } catch (error) {
      outcome = error;
    }
    if (!mounted) return;
    // When the sign-in ended, AppGate has already removed this route (it is
    // still mounted while it animates away). Popping again would take the
    // root screen with it.
    final ModalRoute<Object?>? route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    Navigator.of(context).pop(outcome);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final HouseStrings strings = ref.watch(houseStringsProvider);
    final ThemeData theme = Theme.of(context);
    final bool plan = widget.kind == HouseTaskKind.naksha;
    final List<String> steps =
        plan ? strings.makingNakshaSteps : strings.makingKharchaSteps;
    final int current = _step.clamp(0, steps.length - 1);

    // Back would leave the request running with nowhere to land.
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SizedBox(
                  width: 44,
                  height: 44,
                  child: CircularProgressIndicator(),
                ),
                const SizedBox(height: 28),
                Text(
                  plan ? strings.makingNakshaTitle : strings.makingKharchaTitle,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                for (int i = 0; i < steps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          i < current
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          size: 20,
                          color: i <= current
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outlineVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            steps[i],
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: i <= current
                                  ? theme.colorScheme.onSurface
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  strings.makingNote,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One plot: its plan and its cost, each with what can be done next.
class HouseResultScreen extends ConsumerStatefulWidget {
  const HouseResultScreen({
    super.key,
    required this.sessionId,
    this.showKharcha = false,
    this.notesNotUsed = false,
  });

  final String sessionId;

  /// Open on the cost rather than the plan.
  final bool showKharcha;

  /// The user wrote wishes and the plan was made without them.
  final bool notesNotUsed;

  @override
  ConsumerState<HouseResultScreen> createState() => _HouseResultScreenState();
}

class _HouseResultScreenState extends ConsumerState<HouseResultScreen> {
  late bool _showKharcha = widget.showKharcha;
  late bool _notesNotUsed = widget.notesNotUsed;
  int _floor = 0;
  bool _sharing = false;

  HouseActions get _actions => ref.read(houseActionsProvider);

  /// A request is on its way. A second tap before the "being made" screen
  /// has covered the button must not send a second one: each plan is one of
  /// the day's three.
  bool _busy = false;

  Future<void> _once(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
    } finally {
      _busy = false;
    }
  }

  Future<void> _makeNaksha() => _once(() async {
        final HouseResult? result = await runHouseTask(
          context,
          ref,
          kind: HouseTaskKind.naksha,
          task: () => _actions.makeNaksha(sessionId: widget.sessionId),
        );
        if (result != null && mounted) setState(() => _showKharcha = false);
      });

  Future<void> _makeKharcha() => _once(() async {
        final HouseResult? result = await runHouseTask(
          context,
          ref,
          kind: HouseTaskKind.kharcha,
          task: () => _actions.makeKharcha(sessionId: widget.sessionId),
        );
        if (result != null && mounted) setState(() => _showKharcha = true);
      });

  Future<void> _change() => _once(_askAndChange);

  Future<void> _askAndChange() async {
    final String? changes = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext _) => const _ChangeSheet(),
    );
    if (changes == null || !mounted) return;
    final HouseResult? result = await runHouseTask(
      context,
      ref,
      kind: HouseTaskKind.naksha,
      task: () => _actions.changeNaksha(widget.sessionId, changes),
    );
    if (result != null && mounted) {
      setState(() {
        _floor = 0;
        // The new plan was made from what they wrote.
        _notesNotUsed = false;
      });
    }
  }

  Future<void> _share(HouseSession session, HouseStrings strings) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final String caption = strings.shareCaption
        .replaceFirst('{app}', ref.read(remoteConfigProvider).appName);
    final Naksha? naksha = session.naksha;
    final Kharcha? kharcha = session.kharcha;
    try {
      if (_showKharcha && kharcha != null) {
        ref.read(analyticsProvider).houseShared('kharcha');
        await ref.read(houseShareProvider)(
          text: _kharchaText(session, kharcha, strings, caption),
        );
      } else if (naksha != null) {
        ref.read(analyticsProvider).houseShared('naksha');
        final PlanFloor floor =
            naksha.floors[_floor.clamp(0, naksha.floors.length - 1)];
        await ref.read(houseShareProvider)(
          text: '${_title(session, strings)}\n$caption',
          png: await nakshaPng(naksha: naksha, floor: floor, strings: strings),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.errorFailed)));
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  static String _title(HouseSession session, HouseStrings strings) {
    final HouseForm form = session.form;
    return '${form.widthFt} × ${form.lengthFt} ${strings.feet} · '
        '${form.floorsLabel} · ${strings.qualities[form.quality]}';
  }

  static String _kharchaText(
    HouseSession session,
    Kharcha kharcha,
    HouseStrings strings,
    String caption,
  ) =>
      <String>[
        '${strings.estimate}: ${strings.money(kharcha.total)}',
        _title(session, strings),
        strings.estimateRange
            .replaceFirst('{low}', strings.money(kharcha.low))
            .replaceFirst('{high}', strings.money(kharcha.high)),
        '',
        for (final CostItem item in kharcha.items)
          '${strings.costHead(item.key)}: ${strings.money(item.amount)} '
              '(${item.percent}%)',
        '',
        strings.estimateNote,
        caption,
      ].join('\n');

  @override
  Widget build(BuildContext context) {
    final HouseStrings strings = ref.watch(houseStringsProvider);
    final HouseSession? session = ref.watch(
      houseSessionsProvider.select(
        (AsyncValue<List<HouseSession>> list) =>
            findHouseSession(list, widget.sessionId),
      ),
    );
    final ThemeData theme = Theme.of(context);
    if (session == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(strings.errorFailed)),
      );
    }
    final bool canShare = _showKharcha
        ? session.kharcha != null
        : session.naksha != null;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              session.form.pincode,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            // One line each, whatever the text size: the bar does not grow.
            Text(
              _title(session, strings),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          if (canShare)
            Semantics(
              identifier: 'house_share_button',
              child: IconButton(
                tooltip: strings.share,
                onPressed:
                    _sharing ? null : () => _share(session, strings),
                icon: const Icon(Icons.share_outlined),
              ),
            ),
        ],
      ),
      body: SafeArea(
        // Not a lazy list: there is one screenful or two of it, and what is
        // below the drawing (the note on what it is, the buttons) has to be
        // there for a screen reader and the end-to-end flows to find.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: <ButtonSegment<bool>>[
                ButtonSegment<bool>(value: false, label: Text(strings.naksha)),
                ButtonSegment<bool>(value: true, label: Text(strings.kharcha)),
              ],
              selected: <bool>{_showKharcha},
              onSelectionChanged: (Set<bool> selected) =>
                  setState(() => _showKharcha = selected.first),
            ),
            const SizedBox(height: 20),
            if (_showKharcha)
              ..._kharchaTab(session, strings, theme)
            else
              ..._nakshaTab(session, strings, theme),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _nakshaTab(
    HouseSession session,
    HouseStrings strings,
    ThemeData theme,
  ) {
    final Naksha? naksha = session.naksha;
    final NakshaStatus? status = session.nakshaStateAt(DateTime.now().toUtc());
    if (naksha == null) {
      final bool making = status == NakshaStatus.processing;
      return <Widget>[
        _Empty(
          icon: making ? Icons.hourglass_top : Icons.grid_view_outlined,
          text: making
              ? strings.nakshaInProgress
              : status == NakshaStatus.failed
                  ? strings.nakshaFailed
                  : strings.noNakshaYet,
        ),
        if (!making)
          Semantics(
            identifier: 'house_make_naksha_for_this',
            child: FilledButton.icon(
              onPressed: _makeNaksha,
              icon: const Icon(Icons.grid_view_outlined),
              label: Text(strings.makeNakshaForThis),
            ),
          ),
      ];
    }
    final int floorIndex = _floor.clamp(0, naksha.floors.length - 1);
    return <Widget>[
      if (_notesNotUsed) ...<Widget>[
        _Note(text: strings.notesNotUsed, icon: Icons.info_outline),
        const SizedBox(height: 12),
      ],
      if (naksha.floors.length > 1) ...<Widget>[
        Wrap(
          spacing: 8,
          children: <Widget>[
            for (int i = 0; i < naksha.floors.length; i++)
              ChoiceChip(
                label: Text(strings.floorName(naksha.floors[i].level)),
                selected: i == floorIndex,
                onSelected: (bool _) => setState(() => _floor = i),
              ),
          ],
        ),
        const SizedBox(height: 12),
      ],
      Semantics(
        identifier: 'house_naksha_drawing',
        // A drawing says nothing to someone who cannot see it: its rooms and
        // their sizes are read out instead.
        label: _spoken(naksha.floors[floorIndex], strings),
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: _ZoomablePlan(
            child: NakshaView(
              naksha: naksha,
              floor: naksha.floors[floorIndex],
              strings: strings,
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      _Note(text: strings.conceptNote),
      const SizedBox(height: 20),
      Semantics(
        identifier: 'house_change_button',
        child: OutlinedButton.icon(
          onPressed: _change,
          icon: const Icon(Icons.refresh),
          label: Text(strings.change),
        ),
      ),
      const SizedBox(height: 12),
      Semantics(
        identifier: 'house_kharcha_for_this',
        child: FilledButton.icon(
          onPressed: session.kharcha == null
              ? _makeKharcha
              : () => setState(() => _showKharcha = true),
          icon: const Icon(Icons.currency_rupee),
          label: Text(
            session.kharcha == null
                ? strings.getKharchaForThis
                : strings.viewKharcha,
          ),
        ),
      ),
    ];
  }

  List<Widget> _kharchaTab(
    HouseSession session,
    HouseStrings strings,
    ThemeData theme,
  ) {
    final Kharcha? kharcha = session.kharcha;
    if (kharcha == null) {
      return <Widget>[
        _Empty(icon: Icons.currency_rupee, text: strings.noKharchaYet),
        Semantics(
          identifier: 'house_get_kharcha_for_this',
          child: FilledButton.icon(
            onPressed: _makeKharcha,
            icon: const Icon(Icons.currency_rupee),
            label: Text(strings.getKharcha),
          ),
        ),
      ];
    }
    return <Widget>[
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                strings.estimate,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                strings.money(kharcha.total),
                style: theme.textTheme.displaySmall,
              ),
              const SizedBox(height: 4),
              Text(
                strings.estimateRange
                    .replaceFirst('{low}', strings.money(kharcha.low))
                    .replaceFirst('{high}', strings.money(kharcha.high)),
                style: theme.textTheme.bodyMedium,
              ),
              const Divider(height: 28),
              _Stat(
                label: strings.statArea,
                value: '${_grouped(kharcha.builtUpSqft)} ${strings.sqft}',
              ),
              _Stat(
                label: strings.statRate,
                value: '₹${_grouped(kharcha.ratePerSqft)} ${strings.perSqft}',
              ),
              _Stat(label: strings.statFloors, value: session.form.floorsLabel),
            ],
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text(strings.breakdown, style: theme.textTheme.titleMedium),
      const SizedBox(height: 12),
      for (final CostItem item in kharcha.items)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(child: Text(strings.costHead(item.key))),
                  Text(
                    '${strings.money(item.amount)}  ·  ${item.percent}%',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: item.percent / 100,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
              ),
            ],
          ),
        ),
      const SizedBox(height: 8),
      // Never without this: the figure is an estimate, and must say so.
      _Note(text: strings.estimateNote),
      if (session.naksha == null) ...<Widget>[
        const SizedBox(height: 20),
        Semantics(
          identifier: 'house_make_naksha_for_this',
          child: OutlinedButton.icon(
            onPressed: _makeNaksha,
            icon: const Icon(Icons.grid_view_outlined),
            label: Text(strings.makeNakshaForThis),
          ),
        ),
      ],
    ];
  }

  /// The plan in words: the floor, then each room with its size in feet.
  static String _spoken(PlanFloor floor, HouseStrings strings) => <String>[
        '${strings.naksha}, ${strings.floorName(floor.level)}',
        for (final PlanRoom room in floor.rooms)
          '${strings.roomName(room)} '
              '${_trim(room.width)} × ${_trim(room.depth)} ${strings.feet}',
      ].join('. ');

  static String _trim(double feet) =>
      feet == feet.roundToDouble() ? '${feet.round()}' : '$feet';

  /// 1200 as 1,200 and 120000 as 1,20,000, the way amounts are written in
  /// India.
  static String _grouped(int value) {
    final String digits = value.toString();
    if (digits.length <= 3) return digits;
    final String lastThree = digits.substring(digits.length - 3);
    final String rest = digits.substring(0, digits.length - 3);
    final StringBuffer out = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i).isEven) out.write(',');
      out.write(rest[i]);
    }
    return '$out,$lastThree';
  }
}

/// The drawing, which can be pinched larger and then dragged about. Until it
/// has been enlarged a drag is left to the page: a plan fills most of the
/// screen, and would otherwise be a place where the page cannot be scrolled.
class _ZoomablePlan extends StatefulWidget {
  const _ZoomablePlan({required this.child});

  final Widget child;

  @override
  State<_ZoomablePlan> createState() => _ZoomablePlanState();
}

class _ZoomablePlanState extends State<_ZoomablePlan> {
  static const double _maxScale = 4;

  /// Above this it counts as enlarged. Not exactly 1: a pinch that ends
  /// "back at full size" rarely ends on it.
  static const double _enlargedAbove = 1.01;

  final TransformationController _controller = TransformationController();
  bool _enlarged = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTransform);
  }

  void _onTransform() {
    final bool enlarged =
        _controller.value.getMaxScaleOnAxis() > _enlargedAbove;
    if (enlarged != _enlarged) setState(() => _enlarged = enlarged);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => InteractiveViewer(
        transformationController: _controller,
        maxScale: _maxScale,
        panEnabled: _enlarged,
        child: widget.child,
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final TextStyle? style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    if (icon == null) return Text(text, style: style);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: <Widget>[
          Icon(icon, size: 48, color: theme.colorScheme.outline),
          const SizedBox(height: 16),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
        ],
      ),
    );
  }
}

/// Asks what to change. Pops with the words, or null when dismissed.
class _ChangeSheet extends ConsumerStatefulWidget {
  const _ChangeSheet();

  @override
  ConsumerState<_ChangeSheet> createState() => _ChangeSheetState();
}

class _ChangeSheetState extends ConsumerState<_ChangeSheet> {
  /// As the server allows (`MAX_CHANGES_LENGTH` in `house_service.ts`).
  static const int _maxLength = 500;

  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final HouseStrings strings = ref.watch(houseStringsProvider);
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(strings.changeTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(strings.changeSubtitle, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          Semantics(
            identifier: 'house_change_field',
            child: TextField(
              controller: _controller,
              autofocus: true,
              minLines: 3,
              maxLines: 5,
              maxLength: _maxLength,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: strings.changeHint,
                hintMaxLines: 3,
                border: const OutlineInputBorder(),
              ),
              onChanged: (String _) => setState(() {}),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            strings.usesOnePlan,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(strings.cancel),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  identifier: 'house_change_confirm',
                  child: FilledButton(
                    onPressed: _controller.text.trim().isEmpty
                        ? null
                        : () => Navigator.of(context)
                            .pop(_controller.text.trim()),
                    child: Text(strings.changeConfirm),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
