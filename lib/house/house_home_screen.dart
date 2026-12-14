import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../screens/profile_screen.dart';
import '../services/analytics.dart';
import '../widgets/track_view.dart';
import 'house_models.dart';
import 'house_providers.dart';
import 'house_result_screen.dart';
import 'house_strings.dart';
import 'naksha_view.dart';

/// The app's home for everyone who is signed in (owner's decision,
/// 2026-12-14): a form that makes a floor plan and a building cost for a
/// plot, and the plots made so far.
class HouseHomeScreen extends ConsumerStatefulWidget {
  const HouseHomeScreen({super.key});

  @override
  ConsumerState<HouseHomeScreen> createState() => _HouseHomeScreenState();
}

class _HouseHomeScreenState extends ConsumerState<HouseHomeScreen> {
  int _tab = 0;

  void _select(int tab) {
    if (tab == _tab) return;
    setState(() => _tab = tab);
    if (tab == 1) {
      ref.read(analyticsProvider).houseHistoryViewed(
            plots: ref.read(houseSessionsProvider).value?.length ?? 0,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final HouseStrings strings = ref.watch(houseStringsProvider);
    return TrackView(
      onView: (Analytics analytics) => analytics.houseHomeViewed(),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          // Both tabs are kept alive: what was typed on the form is still
          // there after a look at History.
          child: Semantics(
            identifier: 'house_home',
            container: true,
            child: IndexedStack(
              index: _tab,
              children: const <Widget>[_FormTab(), _HistoryTab()],
            ),
          ),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _select,
          destinations: <Widget>[
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home),
              label: strings.tabHome,
            ),
            NavigationDestination(
              icon: const Icon(Icons.history),
              label: strings.tabHistory,
            ),
          ],
        ),
      ),
    );
  }
}

/// The title of a tab, how many plans are left today, and the way to
/// Settings.
class _Header extends ConsumerWidget {
  const _Header({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final HouseStrings strings = ref.watch(houseStringsProvider);
    final HouseQuota? quota = ref.watch(houseQuotaProvider).value;
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (quota != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Semantics(
                    identifier: 'house_quota',
                    child: Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.bolt, size: 18),
                      label: Text(
                        quota.remaining > 0
                            ? strings.plansLeft
                                .replaceFirst('{n}', '${quota.remaining}')
                            : strings.noPlansLeft,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Semantics(
            identifier: 'house_settings_button',
            child: IconButton(
              tooltip: strings.settings,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (BuildContext _) => const ProfileScreen(),
                ),
              ),
              icon: const Icon(Icons.settings_outlined),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormTab extends ConsumerStatefulWidget {
  const _FormTab();

  @override
  ConsumerState<_FormTab> createState() => _FormTabState();
}

class _FormTabState extends ConsumerState<_FormTab> {
  /// As the server checks them (`house_inputs.ts`).
  static const int _minSideFt = 10;
  static const int _maxSideFt = 200;
  static const int _maxUpperFloors = 3;
  static const int _maxNotesLength = 500;
  static final RegExp _pincode = RegExp(r'^[1-9]\d{5}$');

  final TextEditingController _pin = TextEditingController();
  final TextEditingController _width = TextEditingController();
  final TextEditingController _length = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  int _upperFloors = 0;
  HouseQuality _quality = HouseQuality.standard;
  HouseScope _scope = HouseScope.full;

  /// Shown under the fields only once the user has tried to go on.
  bool _checked = false;

  /// A request is on its way; see `_once` in the result screen.
  bool _busy = false;

  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    _pin.dispose();
    _width.dispose();
    _length.dispose();
    _notes.dispose();
    super.dispose();
  }

  int? _side(TextEditingController controller) {
    final int? feet = int.tryParse(controller.text.trim());
    return feet != null && feet >= _minSideFt && feet <= _maxSideFt
        ? feet
        : null;
  }

  /// The form, or null (and the errors shown) when a field is wrong.
  HouseForm? _read() {
    final String pincode = _pin.text.trim();
    final int? widthFt = _side(_width);
    final int? lengthFt = _side(_length);
    if (!_pincode.hasMatch(pincode) || widthFt == null || lengthFt == null) {
      setState(() => _checked = true);
      // The fields that are wrong are at the top and the buttons at the
      // bottom: without this a tap would seem to do nothing.
      unawaited(
        _scroll.animateTo(
          0,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ),
      );
      return null;
    }
    return HouseForm(
      pincode: pincode,
      widthFt: widthFt,
      lengthFt: lengthFt,
      upperFloors: _upperFloors,
      quality: _quality,
      scope: _scope,
      notes: _notes.text.trim(),
    );
  }

  Future<void> _make(HouseTaskKind kind) async {
    if (_busy) return;
    final HouseForm? form = _read();
    if (form == null) return;
    FocusScope.of(context).unfocus();
    final HouseActions actions = ref.read(houseActionsProvider);
    _busy = true;
    final HouseResult? result;
    try {
      result = await runHouseTask(
        context,
        ref,
        kind: kind,
        task: () => kind == HouseTaskKind.naksha
            ? actions.makeNaksha(form: form)
            : actions.makeKharcha(form: form),
      );
    } finally {
      _busy = false;
    }
    if (result == null || !mounted) return;
    final HouseResult made = result;
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext _) => HouseResultScreen(
            sessionId: made.session.id,
            showKharcha: kind == HouseTaskKind.kharcha,
            notesNotUsed: made.notesApplied == false,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final HouseStrings strings = ref.watch(houseStringsProvider);
    final ThemeData theme = Theme.of(context);
    final String? pinError = _checked && !_pincode.hasMatch(_pin.text.trim())
        ? strings.pincodeError
        : null;
    final String? widthError =
        _checked && _side(_width) == null ? strings.sideError : null;
    final String? lengthError =
        _checked && _side(_length) == null ? strings.sideError : null;

    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: 20, bottom: 8),
          child: Text(text, style: theme.textTheme.titleSmall),
        );

    Widget sideField(
      String identifier,
      TextEditingController controller,
      String title,
      String hint,
      String? error,
    ) =>
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              label(title),
              Semantics(
                identifier: identifier,
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    suffixText: strings.feet,
                    helperText: hint,
                    errorText: error,
                    errorMaxLines: 2,
                  ),
                  onChanged: (String _) {
                    if (_checked) setState(() {});
                  },
                ),
              ),
            ],
          ),
        );

    // Not a lazy list: the whole form is one screenful or two, and a field
    // scrolled out of view must keep what was typed in it.
    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
        _Header(title: strings.homeTitle, subtitle: strings.homeSubtitle),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              label(strings.fieldPincode),
              Semantics(
                identifier: 'house_pincode_field',
                child: TextField(
                  controller: _pin,
                  keyboardType: TextInputType.number,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    errorText: pinError,
                  ),
                  onChanged: (String _) {
                    if (_checked) setState(() {});
                  },
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  sideField(
                    'house_width_field',
                    _width,
                    strings.fieldWidth,
                    strings.fieldWidthHint,
                    widthError,
                  ),
                  const SizedBox(width: 12),
                  sideField(
                    'house_length_field',
                    _length,
                    strings.fieldLength,
                    strings.fieldLengthHint,
                    lengthError,
                  ),
                ],
              ),
              label(strings.fieldFloors),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: <ButtonSegment<int>>[
                  for (int floors = 0; floors <= _maxUpperFloors; floors++)
                    ButtonSegment<int>(
                      value: floors,
                      label: Text(floors == 0 ? 'G' : 'G+$floors'),
                    ),
                ],
                selected: <int>{_upperFloors},
                onSelectionChanged: (Set<int> selected) =>
                    setState(() => _upperFloors = selected.first),
              ),
              label(strings.fieldQuality),
              SegmentedButton<HouseQuality>(
                showSelectedIcon: false,
                segments: <ButtonSegment<HouseQuality>>[
                  for (final HouseQuality quality in HouseQuality.values)
                    ButtonSegment<HouseQuality>(
                      value: quality,
                      label: Text(strings.qualities[quality]!),
                    ),
                ],
                selected: <HouseQuality>{_quality},
                onSelectionChanged: (Set<HouseQuality> selected) =>
                    setState(() => _quality = selected.first),
              ),
              label(strings.fieldScope),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  for (final HouseScope scope in HouseScope.values)
                    ChoiceChip(
                      label: Text(strings.scopes[scope]!),
                      selected: scope == _scope,
                      onSelected: (bool _) => setState(() => _scope = scope),
                    ),
                ],
              ),
              label(strings.fieldNotes),
              Semantics(
                identifier: 'house_notes_field',
                child: TextField(
                  controller: _notes,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: _maxNotesLength,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    hintText: strings.notesHint,
                    hintMaxLines: 2,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                identifier: 'house_make_naksha_button',
                child: FilledButton.icon(
                  onPressed: () => _make(HouseTaskKind.naksha),
                  icon: const Icon(Icons.grid_view_outlined),
                  label: Text(strings.makeNaksha),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Semantics(
                identifier: 'house_get_kharcha_button',
                child: OutlinedButton.icon(
                  onPressed: () => _make(HouseTaskKind.kharcha),
                  icon: const Icon(Icons.currency_rupee),
                  label: Text(strings.getKharcha),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                ),
              ),
            ],
          ),
        ),
        ],
      ),
    );
  }
}

class _HistoryTab extends ConsumerWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final HouseStrings strings = ref.watch(houseStringsProvider);
    final AsyncValue<List<HouseSession>> sessions =
        ref.watch(houseSessionsProvider);
    final ThemeData theme = Theme.of(context);
    final Widget header = _Header(
      title: strings.historyTitle,
      subtitle: strings.historySubtitle,
    );

    Widget message(IconData icon, String title, {String? body, Widget? action}) =>
        ListView(
          children: <Widget>[
            header,
            const SizedBox(height: 64),
            Icon(icon, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            if (body != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(40, 8, 40, 0),
                child: Text(body, textAlign: TextAlign.center),
              ),
            if (action != null) Center(child: action),
          ],
        );

    final List<HouseSession>? list = sessions.value;
    if (list == null) {
      if (sessions.isLoading) {
        return Column(
          children: <Widget>[
            header,
            const Expanded(child: Center(child: CircularProgressIndicator())),
          ],
        );
      }
      return message(
        Icons.cloud_off_outlined,
        strings.historyError,
        action: TextButton(
          onPressed: () =>
              ref.read(houseSessionsProvider.notifier).reload(),
          child: Text(strings.retry),
        ),
      );
    }
    if (list.isEmpty) {
      return message(
        Icons.history,
        strings.historyEmptyTitle,
        body: strings.historyEmptyBody,
      );
    }
    return RefreshIndicator(
      onRefresh: () => ref.read(houseSessionsProvider.notifier).reload(),
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 24),
        itemCount: list.length + 1,
        separatorBuilder: (BuildContext _, int index) =>
            SizedBox(height: index == 0 ? 0 : 12),
        itemBuilder: (BuildContext context, int index) => index == 0
            ? header
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _PlotCard(session: list[index - 1], strings: strings),
              ),
      ),
    );
  }
}

/// One plot in History: what it is, and its plan and cost, each either to
/// look at or still to make.
class _PlotCard extends ConsumerWidget {
  const _PlotCard({required this.session, required this.strings});

  final HouseSession session;
  final HouseStrings strings;

  void _open(BuildContext context, WidgetRef ref, {required bool kharcha}) {
    ref.read(analyticsProvider).housePlotOpened(
          hasPlan: session.naksha != null,
          hasCost: session.kharcha != null,
        );
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (BuildContext _) =>
              HouseResultScreen(sessionId: session.id, showKharcha: kharcha),
        ),
      ),
    );
  }

  String _when(BuildContext context) {
    final DateTime made = session.createdAt.toLocal();
    final DateTime now = DateTime.now();
    final MaterialLocalizations words = MaterialLocalizations.of(context);
    final String time = words.formatTimeOfDay(TimeOfDay.fromDateTime(made));
    final bool sameDay =
        made.year == now.year && made.month == now.month && made.day == now.day;
    return sameDay
        ? '${strings.today}, $time'
        : '${words.formatShortDate(made)}, $time';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ThemeData theme = Theme.of(context);
    final HouseForm form = session.form;
    final Naksha? naksha = session.naksha;
    final NakshaStatus? status = session.nakshaStateAt(DateTime.now().toUtc());
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context, ref, kharcha: naksha == null),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: <Widget>[
              Row(
                children: <Widget>[
                  SizedBox(
                    width: 64,
                    height: 64,
                    child: naksha == null
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.currency_rupee,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          )
                        : Center(
                            child: NakshaView(
                              naksha: naksha,
                              floor: naksha.floors.first,
                              strings: strings,
                              compact: true,
                            ),
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(form.pincode, style: theme.textTheme.titleMedium),
                        Text(
                          '${form.widthFt} × ${form.lengthFt} ${strings.feet} · '
                          '${form.floorsLabel} · '
                          '${strings.qualities[form.quality]}',
                          style: theme.textTheme.bodyMedium,
                        ),
                        Text(
                          status == NakshaStatus.processing
                              ? strings.nakshaInProgress
                              : _when(context),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _open(context, ref, kharcha: false),
                      child: Text(
                        naksha == null
                            ? strings.makeNakshaForThis
                            : strings.viewNaksha,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _open(context, ref, kharcha: true),
                      child: Text(
                        session.kharcha == null
                            ? strings.getKharcha
                            : strings.viewKharcha,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
