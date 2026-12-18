import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import '../screens/profile_screen.dart';
import '../services/analytics.dart';
import '../widgets/track_view.dart';
import 'house_choices_editor.dart';
import 'house_models.dart';
import 'house_providers.dart';
import 'house_result_screen.dart';
import 'house_strings.dart';
import 'house_widgets.dart';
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
    final ColorScheme colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (quota != null) ...<Widget>[
                  const SizedBox(height: 10),
                  Semantics(
                    identifier: 'house_quota',
                    child: _QuotaPill(
                      text: quota.remaining > 0
                          ? strings.plansLeft(quota.remaining)
                          : strings.noPlansLeft,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            identifier: 'house_settings_button',
            child: IconButton.outlined(
              tooltip: strings.settings,
              style: IconButton.styleFrom(
                backgroundColor: colors.surfaceContainerLowest,
                side: BorderSide(color: colors.outlineVariant),
              ),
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

/// How many plans are left today, in marigold: a count, not a warning.
class _QuotaPill extends StatelessWidget {
  const _QuotaPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.bolt, size: 16, color: colors.onTertiaryContainer),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.onTertiaryContainer,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A white card with a thin line, as every block of the form.
class _FormCard extends StatelessWidget {
  const _FormCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    // A Material, not a coloured box: the Vastu switch's ink needs one.
    return Material(
      color: theme.colorScheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          ...children,
        ],
      ),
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
  static final RegExp _pincode = RegExp(r'^[1-9]\d{5}$');

  final TextEditingController _pin = TextEditingController();
  final TextEditingController _width = TextEditingController();
  final TextEditingController _length = TextEditingController();
  PlanChoices _choices = const PlanChoices();
  int _upperFloors = 0;
  HouseQuality _quality = HouseQuality.standard;
  HouseScope _scope = HouseScope.full;

  /// Shown under the fields only once the user has tried to go on.
  bool _checked = false;

  /// A request is on its way; see `_once` in the result screen.
  bool _busy = false;

  /// "More options" (toilets, quality, what is built) is open.
  bool _more = false;

  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    _pin.dispose();
    _width.dispose();
    _length.dispose();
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
      choices: _choices,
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

    final ColorScheme colors = theme.colorScheme;
    Widget label(String text) => Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12.5,
              color: colors.onSurfaceVariant,
            ),
          ),
        );

    InputDecoration fieldLook({String? suffix, String? helper, String? error}) =>
        InputDecoration(
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          suffixText: suffix,
          helperText: helper,
          errorText: error,
          errorMaxLines: 2,
          helperMaxLines: 2,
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
                  decoration: fieldLook(
                    suffix: strings.feet,
                    helper: hint,
                    error: error,
                  ),
                  onChanged: (String _) {
                    if (_checked) setState(() {});
                  },
                ),
              ),
            ],
          ),
        );

    final Widget plotCard = _FormCard(
      title: strings.l.houseSectionPlot,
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
            decoration: fieldLook(error: pinError),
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
            const SizedBox(width: 10),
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
        HouseSegmentTrack<int>(
          key: const ValueKey<String>('house_floors'),
          options: <int>[for (int f = 0; f <= _maxUpperFloors; f++) f],
          selected: _upperFloors,
          label: (int floors) => floors == 0 ? 'G' : 'G+$floors',
          onSelected: (int floors) => setState(() => _upperFloors = floors),
        ),
      ],
    );

    final Widget homeCard = _FormCard(
      title: strings.l.houseSectionHome,
      children: <Widget>[
        // Wishes as choices (2026-12-17): plans are made by code, no AI.
        HouseChoicesEditor(
          value: _choices,
          strings: strings,
          upperFloors: _upperFloors,
          showToilets: false,
          onChanged: (PlanChoices next) => setState(() => _choices = next),
        ),
      ],
    );

    final Widget moreCard = _FormCard(
      title: strings.fieldQuality,
      children: <Widget>[
        const SizedBox(height: 8),
        HouseSegmentTrack<HouseQuality>(
          key: const ValueKey<String>('house_quality'),
          options: HouseQuality.values,
          selected: _quality,
          label: (HouseQuality quality) => strings.qualities[quality]!,
          onSelected: (HouseQuality quality) =>
              setState(() => _quality = quality),
        ),
        label(strings.l.houseChoiceToilets),
        HouseToiletChoices(
          value: _choices,
          strings: strings,
          onChanged: (PlanChoices next) => setState(() => _choices = next),
        ),
        label(strings.fieldScope),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final HouseScope scope in HouseScope.values)
              HouseChoicePill(
                identifier: 'house_scope_${scope.name}',
                label: strings.scopes[scope]!,
                selected: scope == _scope,
                onTap: () => setState(() => _scope = scope),
              ),
          ],
        ),
      ],
    );

    return Column(
      children: <Widget>[
        Expanded(
          // Not a lazy list: the whole form is one screenful or two, and a
          // field scrolled out of view must keep what was typed in it.
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _Header(title: strings.homeTitle, subtitle: strings.homeSubtitle),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const SizedBox(height: 6),
                      plotCard,
                      const SizedBox(height: 12),
                      homeCard,
                      const SizedBox(height: 4),
                      Semantics(
                        identifier: 'house_more_options',
                        child: TextButton.icon(
                          onPressed: () => setState(() => _more = !_more),
                          icon: Icon(
                            _more ? Icons.expand_less : Icons.expand_more,
                          ),
                          label: Text(
                            _more
                                ? strings.l.houseFewerOptions
                                : strings.l.houseMoreOptions,
                          ),
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 200),
                        alignment: Alignment.topCenter,
                        child: _more ? moreCard : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Pinned: the two things to do are always in reach.
        DecoratedBox(
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(top: BorderSide(color: colors.outlineVariant)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Semantics(
                  identifier: 'house_make_naksha_button',
                  child: FilledButton(
                    onPressed: () => _make(HouseTaskKind.naksha),
                    child: Text(strings.makeNaksha),
                  ),
                ),
                Semantics(
                  identifier: 'house_get_kharcha_button',
                  child: TextButton(
                    onPressed: () => _make(HouseTaskKind.kharcha),
                    child: Text(strings.getKharcha),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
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
