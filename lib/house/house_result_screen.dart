import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../providers.dart';
import 'house_3d_model.dart';
import 'house_choices_editor.dart';
import 'house_3d_view.dart';
import 'house_models.dart';
import 'house_pack.dart';
import 'house_providers.dart';
import 'house_strings.dart';
import 'house_widgets.dart';
import 'naksha_view.dart';

/// A file handed to the share sheet: a plan or the 3D view as a PNG, or the
/// house pack as a PDF.
@immutable
class HouseShareFile {
  const HouseShareFile({
    required this.bytes,
    required this.mimeType,
    required this.name,
  });

  /// A plan or a 3D view, as the share sheet names it.
  const HouseShareFile.png(this.bytes)
      : mimeType = 'image/png',
        name = 'naksha.png';

  final Uint8List bytes;
  final String mimeType;
  final String name;
}

/// Hands a plan or a 3D view (a picture), a cost (words) or the house pack
/// (a PDF) to the phone's share sheet. A provider so tests can see what
/// would have been shared.
typedef HouseShare = Future<void> Function({
  required String text,
  HouseShareFile? file,
});

final Provider<HouseShare> houseShareProvider = Provider<HouseShare>(
  (Ref ref) => ({required String text, HouseShareFile? file}) async {
    await SharePlus.instance.share(
      ShareParams(
        text: text,
        files: file == null
            ? null
            : <XFile>[
                XFile.fromData(
                  file.bytes,
                  mimeType: file.mimeType,
                  name: file.name,
                ),
              ],
        fileNameOverrides: file == null ? null : <String>[file.name],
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

/// The result screen's tabs.
enum _HouseTab { naksha, kharcha, model3d }

/// One plot: its plan, its cost and its 3D model, each with what can be done
/// next.
class HouseResultScreen extends ConsumerStatefulWidget {
  const HouseResultScreen({
    super.key,
    required this.sessionId,
    this.showKharcha = false,
  });

  final String sessionId;

  /// Open on the cost rather than the plan.
  final bool showKharcha;

  @override
  ConsumerState<HouseResultScreen> createState() => _HouseResultScreenState();
}

class _HouseResultScreenState extends ConsumerState<HouseResultScreen> {
  late _HouseTab _tab =
      widget.showKharcha ? _HouseTab.kharcha : _HouseTab.naksha;
  int _floor = 0;
  bool _sharing = false;

  /// The house pack is being made: its button shows it and does nothing.
  bool _packing = false;

  /// Kept here, not in the 3D view, so it survives a visit to another tab.
  House3dMode _mode3d = House3dMode.dollhouse;

  /// The 3D drawing's boundary, to share it as a picture.
  final GlobalKey _picture3d = GlobalKey();

  /// A picture of the 3D drawing as shown, this many times its size on
  /// screen: as sharp as the plan's picture.
  static const double _picture3dScale = 4;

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
        if (result != null && mounted) setState(() => _tab = _HouseTab.naksha);
      });

  Future<void> _makeKharcha() => _once(() async {
        final HouseResult? result = await runHouseTask(
          context,
          ref,
          kind: HouseTaskKind.kharcha,
          task: () => _actions.makeKharcha(sessionId: widget.sessionId),
        );
        if (result != null && mounted) setState(() => _tab = _HouseTab.kharcha);
      });

  Future<void> _change() => _once(_askAndChange);

  Future<void> _askAndChange() async {
    final HouseSession? session = _session;
    if (session == null) return;
    final PlanChoices? choices = await showModalBottomSheet<PlanChoices>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (BuildContext _) => _ChangeSheet(
        initial: session.plan?.choices ?? session.form.choices,
        upperFloors: session.form.upperFloors,
      ),
    );
    if (choices == null || !mounted) return;
    await _remake(choices);
  }

  /// This plot as it is now (outside build).
  HouseSession? get _session =>
      findHouseSession(ref.read(houseSessionsProvider), widget.sessionId);

  /// The next design of the same choices: free of AI, one of the day's plans.
  Future<void> _another() => _once(() => _remake(null));

  /// A new plan from [choices], or the next design when null.
  Future<void> _remake(PlanChoices? choices) async {
    final HouseResult? result = await runHouseTask(
      context,
      ref,
      kind: HouseTaskKind.naksha,
      task: () => _actions.changeNaksha(widget.sessionId, choices: choices),
    );
    if (result != null && mounted) setState(() => _floor = 0);
  }

  /// The plan's notes in this language, and "design n of total".
  List<Widget> _planNotes(HouseSession session, HouseStrings strings) {
    final PlanInfo? plan = session.plan;
    if (plan == null) return const <Widget>[];
    final List<String> notes = <String>[
      for (final PlanNote note in plan.notes) ?strings.noteText(note),
    ];
    return <Widget>[
      if (plan.variants > 1)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            strings.l.houseDesignOf('${plan.variant + 1}', '${plan.variants}'),
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
      for (final String note in notes) ...<Widget>[
        _Note(text: note, icon: Icons.info_outline),
        const SizedBox(height: 8),
      ],
      if (notes.isNotEmpty) const SizedBox(height: 4),
    ];
  }

  Future<void> _share(HouseSession session, HouseStrings strings) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final String caption = strings.shareCaption
        .replaceFirst('{app}', ref.read(remoteConfigProvider).appName);
    final Naksha? naksha = session.naksha;
    final Kharcha? kharcha = session.kharcha;
    try {
      if (_tab == _HouseTab.model3d && naksha != null) {
        ref.read(analyticsProvider).houseShared('model_3d');
        await ref.read(houseShareProvider)(
          text: '${_title(session, strings)}\n${strings.conceptNote}\n$caption',
          file: HouseShareFile.png(await _picture3dPng()),
        );
      } else if (_tab == _HouseTab.kharcha && kharcha != null) {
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
          file: HouseShareFile.png(
            await nakshaPng(naksha: naksha, floor: floor, strings: strings),
          ),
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

  /// Makes the house pack on the phone and hands it to the share sheet.
  Future<void> _sharePack(HouseSession session, HouseStrings strings) async {
    if (_packing) return;
    setState(() => _packing = true);
    final String caption = strings.shareCaption
        .replaceFirst('{app}', ref.read(remoteConfigProvider).appName);
    final Stopwatch clock = Stopwatch()..start();
    try {
      final HousePack pack =
          await makeHousePack(session: session, strings: strings);
      ref.read(analyticsProvider).housePackShared(
            floors: session.naksha?.floors.length ?? 0,
            pages: pack.pageCount,
            ms: clock.elapsedMilliseconds,
            withCost: session.kharcha != null,
          );
      await ref.read(houseShareProvider)(
        text: '${_title(session, strings)}\n${strings.conceptNote}\n$caption',
        file: HouseShareFile(
          bytes: pack.bytes,
          mimeType: kHousePackMimeType,
          name: pack.fileName,
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.packFailed)));
      }
    } finally {
      if (mounted) setState(() => _packing = false);
    }
  }

  /// The button that makes the house pack, with a spinner while it is made.
  Widget _packButton(HouseSession session, HouseStrings strings) => Semantics(
        identifier: 'house_pack_button',
        child: FilledButton.tonalIcon(
          onPressed: _packing ? null : () => _sharePack(session, strings),
          icon: _packing
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.picture_as_pdf_outlined),
          label: Text(_packing ? strings.packMaking : strings.packButton),
        ),
      );

  /// The house pack offered as a dark card under the model: what it is for
  /// (the builder) and one marigold Send button.
  Widget _packCard(HouseSession session, HouseStrings strings, ThemeData theme) {
    final ColorScheme colors = theme.colorScheme;
    const Color card = Color(0xFF16131F);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.picture_as_pdf_outlined, color: Colors.white, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.l.housePackCardTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _packing ? strings.packMaking : strings.l.housePackCardBody,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.72),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            identifier: 'house_pack_button',
            child: FilledButton(
              onPressed: _packing ? null : () => _sharePack(session, strings),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFF2B455),
                foregroundColor: card,
                minimumSize: const Size(0, 40),
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                textStyle: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: _packing
                  ? SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.onSurface,
                      ),
                    )
                  : Text(strings.l.housePackCardSend),
            ),
          ),
        ],
      ),
    );
  }

  /// The 3D drawing exactly as it is on the screen now.
  Future<Uint8List> _picture3dPng() async {
    final RenderObject? boundary =
        _picture3d.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      throw StateError('The 3D view is not on the screen');
    }
    final ui.Image image =
        await boundary.toImage(pixelRatio: _picture3dScale);
    try {
      final ByteData? bytes =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('The 3D view could not be drawn');
      return bytes.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  void _openTab(_HouseTab tab, HouseSession session) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
    final Naksha? naksha = session.naksha;
    if (tab == _HouseTab.model3d && naksha != null) {
      ref
          .read(analyticsProvider)
          .house3dViewed(floors: naksha.floors.length, mode: _mode3d.name);
    }
  }

  /// "30 × 40 ft · G+1": the plot, as the screen's title.
  static String _sizeLine(HouseSession session, HouseStrings strings) {
    final HouseForm form = session.form;
    return '${form.widthFt} × ${form.lengthFt} ${strings.feet} · '
        '${form.floorsLabel}';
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
    final bool canShare = _tab == _HouseTab.kharcha
        ? session.kharcha != null
        : session.naksha != null;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // One line each, whatever the text size: the bar does not grow.
            Text(
              _sizeLine(session, strings),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              '${session.form.pincode} · '
              '${strings.qualities[session.form.quality]}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          if (canShare)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Semantics(
                identifier: 'house_share_button',
                child: OutlinedButton.icon(
                  onPressed:
                      _sharing ? null : () => _share(session, strings),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: Text(strings.share),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    backgroundColor: theme.colorScheme.surfaceContainerLowest,
                    side: BorderSide(color: theme.colorScheme.outlineVariant),
                    textStyle: theme.textTheme.labelLarge?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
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
            HouseSegmentTrack<_HouseTab>(
              options: const <_HouseTab>[
                _HouseTab.naksha,
                _HouseTab.model3d,
                _HouseTab.kharcha,
              ],
              selected: _tab,
              label: (_HouseTab tab) => switch (tab) {
                _HouseTab.naksha => strings.naksha,
                _HouseTab.model3d => strings.model3dTab,
                _HouseTab.kharcha => strings.kharcha,
              },
              identifierOf: (_HouseTab tab) =>
                  tab == _HouseTab.model3d ? 'house_3d_tab' : null,
              onSelected: (_HouseTab tab) => _openTab(tab, session),
            ),
            const SizedBox(height: 20),
            ...switch (_tab) {
              _HouseTab.naksha => _nakshaTab(session, strings, theme),
              _HouseTab.kharcha => _kharchaTab(session, strings, theme),
              _HouseTab.model3d => _model3dTab(session, strings, theme),
            },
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
      // What the plan could not give (fewer bedrooms, a room that did not
      // fit, a Vastu placement), and which design of the choices this is.
      ..._planNotes(session, strings),
      if (naksha.floors.length > 1) ...<Widget>[
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (int i = 0; i < naksha.floors.length; i++)
              _FloorPill(
                label: strings.floorName(naksha.floors[i].level),
                selected: i == floorIndex,
                onTap: () => setState(() => _floor = i),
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
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: _ZoomablePlan(
              child: NakshaView(
                naksha: naksha,
                floor: naksha.floors[floorIndex],
                strings: strings,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      _Note(text: strings.conceptNote),
      const SizedBox(height: 16),
      // The two ways to change it, side by side; then its cost.
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Semantics(
              identifier: 'house_change_button',
              child: _TwoLineOutlined(
                onPressed: _another,
                icon: Icons.refresh,
                label: strings.change,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Semantics(
              identifier: 'house_change_choices_button',
              child: _TwoLineOutlined(
                onPressed: _change,
                icon: Icons.tune,
                label: strings.l.houseChangeChoices,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Semantics(
        identifier: 'house_kharcha_for_this',
        child: FilledButton.icon(
          onPressed: session.kharcha == null
              ? _makeKharcha
              : () => setState(() => _tab = _HouseTab.kharcha),
          icon: const Icon(Icons.currency_rupee),
          label: Text(
            session.kharcha == null
                ? strings.getKharchaForThis
                : strings.viewKharcha,
          ),
        ),
      ),
      const SizedBox(height: 10),
      _packButton(session, strings),
    ];
  }

  /// The house in 3D, made on the phone from the plan: free, no server.
  List<Widget> _model3dTab(
    HouseSession session,
    HouseStrings strings,
    ThemeData theme,
  ) {
    final Naksha? naksha = session.naksha;
    // No plan yet: the same as the plan tab says, with its button.
    if (naksha == null) return _nakshaTab(session, strings, theme);
    return <Widget>[
      House3dView(
        naksha: naksha,
        strings: strings,
        mode: _mode3d,
        onModeChanged: (House3dMode mode) => setState(() => _mode3d = mode),
        pictureKey: _picture3d,
      ),
      const SizedBox(height: 12),
      _Note(text: strings.model3dHint, icon: Icons.touch_app_outlined),
      const SizedBox(height: 8),
      const SizedBox(height: 12),
      _packCard(session, strings, theme),
      const SizedBox(height: 12),
      // Never without this: the model is the plan's first sketch, in 3D.
      _Note(text: strings.conceptNote),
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
                value: '${groupedIndian(kharcha.builtUpSqft)} ${strings.sqft}',
              ),
              _Stat(
                label: strings.statRate,
                value: '₹${groupedIndian(kharcha.ratePerSqft)} ${strings.perSqft}',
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
                  const SizedBox(width: 8),
                  // Wraps rather than overflows at a large text size.
                  Flexible(
                    child: Text(
                      '${strings.money(item.amount)}  ·  ${item.percent}%',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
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

}

/// The drawing, which can be pinched larger and then dragged about. Until it
/// has been enlarged a drag is left to the page: a plan fills most of the
/// screen, and would otherwise be a place where the page cannot be scrolled.
/// A floor to look at: ink when chosen, white with a line otherwise.
class _FloorPill extends StatelessWidget {
  const _FloorPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? colors.onSurface : colors.surfaceContainerLowest,
        shape: StadiumBorder(
          side: selected
              ? BorderSide.none
              : BorderSide(color: colors.outlineVariant),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: selected ? colors.surface : colors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An outlined violet button whose label may take two lines (half a
/// screen wide, in any of the eight languages).
class _TwoLineOutlined extends StatelessWidget {
  const _TwoLineOutlined({
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label, textAlign: TextAlign.center, maxLines: 2),
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.primary,
        side: BorderSide(color: colors.primary, width: 1.5),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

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
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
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
/// The plan's choices, to change; pops the new choices, or nothing.
class _ChangeSheet extends ConsumerStatefulWidget {
  const _ChangeSheet({required this.initial, required this.upperFloors});

  final PlanChoices initial;
  final int upperFloors;

  @override
  ConsumerState<_ChangeSheet> createState() => _ChangeSheetState();
}

class _ChangeSheetState extends ConsumerState<_ChangeSheet> {
  late PlanChoices _choices = widget.initial;

  @override
  Widget build(BuildContext context) {
    final HouseStrings strings = ref.watch(houseStringsProvider);
    final ThemeData theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(strings.l.houseChoicesSheetTitle, style: theme.textTheme.titleLarge),
            HouseChoicesEditor(
              value: _choices,
              strings: strings,
              upperFloors: widget.upperFloors,
              onChanged: (PlanChoices next) => setState(() => _choices = next),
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
                      onPressed: () => Navigator.of(context).pop(_choices),
                      child: Text(strings.l.houseChoicesSheetConfirm),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
