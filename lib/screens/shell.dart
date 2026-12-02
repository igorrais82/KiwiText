import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/common.dart';
import '../widgets/kiwi_logo.dart';
import '../widgets/reminder_alerts.dart';
import 'notes_screen.dart';
import 'reminders_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';
import 'texts_screen.dart';

enum AppTab { settings, texts, notes, reminders, search }

extension AppTabInfo on AppTab {
  String get label => switch (this) {
    AppTab.settings => 'Настройки',
    AppTab.texts => 'Тексты',
    AppTab.notes => 'Заметки',
    AppTab.reminders => 'Напоминания',
    AppTab.search => 'Поиск',
  };

  String get shortLabel => switch (this) {
    AppTab.settings => 'Настройки',
    AppTab.texts => 'Тексты',
    AppTab.notes => 'Заметки',
    AppTab.reminders => 'Напомин.',
    AppTab.search => 'Поиск',
  };

  IconData get icon => switch (this) {
    AppTab.settings => Icons.tune_rounded,
    AppTab.texts => Icons.article_outlined,
    AppTab.notes => Icons.sticky_note_2_outlined,
    AppTab.reminders => Icons.notifications_none_rounded,
    AppTab.search => Icons.search_rounded,
  };
}

class ShellScreen extends StatefulWidget {
  const ShellScreen({super.key});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  AppTab _tab = AppTab.notes;

  void _select(AppTab tab) => setState(() => _tab = tab);

  Widget _page(AppTab tab) => switch (tab) {
    AppTab.settings => const SettingsScreen(),
    AppTab.texts => const TextsScreen(),
    AppTab.notes => const NotesScreen(),
    AppTab.reminders => const RemindersScreen(),
    AppTab.search => const SearchScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tokens = UiTokens(app.settings.style, KiwiPalette.of(app.settings));
    final desktop = MediaQuery.sizeOf(context).width >= 900;

    return ReminderAlertHost(
      child: Scaffold(
        body: KiwiBackground(
          child: SafeArea(
            bottom: false,
            child: desktop
                ? Row(
                    children: [
                      _DesktopSidebar(
                        current: _tab,
                        onSelect: _select,
                        tokens: tokens,
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            if (tokens.realistic)
                              Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Theme.of(context).colorScheme.primary,
                                      Theme.of(context).colorScheme.primary
                                          .withValues(alpha: 0.2),
                                    ],
                                  ),
                                ),
                              ),
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 260),
                                switchInCurve: Curves.easeOutCubic,
                                switchOutCurve: Curves.easeInCubic,
                                layoutBuilder: (current, previous) => Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ...previous,
                                    if (current != null) current,
                                  ],
                                ),
                                child: KeyedSubtree(
                                  key: ValueKey(_tab),
                                  child: _page(_tab),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Column(
                    children: [
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: KeyedSubtree(
                            key: ValueKey(_tab),
                            child: _page(_tab),
                          ),
                        ),
                      ),
                      _BottomBar(
                        current: _tab,
                        onSelect: _select,
                        tokens: tokens,
                        dueCount: app.dueCount,
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.current,
    required this.onSelect,
    required this.tokens,
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final UiTokens tokens;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final theme = Theme.of(context);
    final p = KiwiPalette.of(app.settings);
    final counts = {
      AppTab.notes: app.notes.length,
      AppTab.texts: app.texts.length,
      AppTab.reminders: app.upcomingReminders.length,
    };

    return Container(
      width: 264,
      margin: tokens.glass ? const EdgeInsets.fromLTRB(10, 10, 0, 10) : null,
      decoration: BoxDecoration(
        color: tokens.glass
            ? p.surface.withValues(alpha: p.dark ? 0.28 : 0.50)
            : p.surface.withValues(alpha: tokens.realistic ? 0.92 : 1),
        borderRadius: tokens.glass ? BorderRadius.circular(26) : null,
        border: tokens.glass
            ? Border.all(
                color: Colors.white.withValues(alpha: p.dark ? 0.16 : 0.65),
              )
            : Border(
                right: BorderSide(color: p.outline.withValues(alpha: 0.75)),
              ),
        boxShadow: tokens.glass
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: p.dark ? 0.30 : 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [const KiwiWordmark(height: 48)],
            ),
          ),
          Divider(color: p.outline.withValues(alpha: 0.55), height: 1),
          const SizedBox(height: 14),
          for (final tab in AppTab.values)
            _SidebarItem(
              tab: tab,
              selected: current == tab,
              count: counts[tab],
              onTap: () => onSelect(tab),
              tokens: tokens,
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
                  decoration: BoxDecoration(
                    color: p.surfaceAlt.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(tokens.radius * 0.8),
                    border: Border.all(color: p.outline.withValues(alpha: 0.6)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        app.settings.dark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        size: 19,
                        color: p.muted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              app.settings.dark
                                  ? 'Тёмная тема'
                                  : 'Светлая тема',
                              style: theme.textTheme.labelLarge,
                            ),
                            Text(
                              app.settings.style.shortLabel,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: p.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Transform.scale(
                        scale: 0.82,
                        child: Switch(
                          value: app.settings.dark,
                          onChanged: app.setDark,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    'KiwiText · прототип 1.1',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: p.muted.withValues(alpha: 0.8),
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

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.tab,
    required this.selected,
    required this.onTap,
    required this.tokens,
    this.count,
  });

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;
  final UiTokens tokens;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = KiwiPalette.of(AppScope.of(context).settings);
    final fg = selected ? p.onAccent : p.ink;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: selected ? p.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(tokens.radius * 0.75),
        child: InkWell(
          borderRadius: BorderRadius.circular(tokens.radius * 0.75),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  height: 28,
                  child: tab == AppTab.notes
                      ? KiwiTabBirdIcon(size: 25, color: fg)
                      : Icon(tab.icon, size: 22, color: fg),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tab.label,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: fg,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                ),
                if (count != null && count! > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? p.onAccent.withValues(alpha: 0.18)
                          : p.surfaceAlt,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '$count',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: selected ? fg : p.muted,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                if (tab == AppTab.reminders &&
                    AppScope.of(context).dueCount > 0)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(left: 6),
                    decoration: const BoxDecoration(
                      color: Color(0xFFB4544A),
                      shape: BoxShape.circle,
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

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.current,
    required this.onSelect,
    required this.tokens,
    required this.dueCount,
  });

  final AppTab current;
  final ValueChanged<AppTab> onSelect;
  final UiTokens tokens;
  final int dueCount;

  @override
  Widget build(BuildContext context) {
    final p = KiwiPalette.of(AppScope.of(context).settings);
    final row = Row(
      children: [
        for (final tab in AppTab.values)
          Expanded(
            child: _BottomItem(
              tab: tab,
              selected: current == tab,
              onTap: () => onSelect(tab),
              tokens: tokens,
              showDue: tab == AppTab.reminders && dueCount > 0,
            ),
          ),
      ],
    );
    if (tokens.glass) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: LiquidGlass(
            borderRadius: 30,
            blur: 30,
            tint: p.accent,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: row,
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.98),
        border: Border(
          top: BorderSide(color: p.outline.withValues(alpha: 0.8), width: 1),
        ),
        boxShadow: tokens.showShadows
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: p.dark ? 0.25 : 0.06),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ]
            : null,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          child: row,
        ),
      ),
    );
  }
}

class _BottomItem extends StatelessWidget {
  const _BottomItem({
    required this.tab,
    required this.selected,
    required this.onTap,
    required this.tokens,
    required this.showDue,
  });

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;
  final UiTokens tokens;
  final bool showDue;

  @override
  Widget build(BuildContext context) {
    final p = KiwiPalette.of(AppScope.of(context).settings);
    final theme = Theme.of(context);
    final fg = selected ? p.accent : p.muted;
    final isNotes = tab == AppTab.notes;

    return InkResponse(
      onTap: onTap,
      radius: 40,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  width: isNotes ? 44 : 36,
                  height: isNotes ? 44 : 34,
                  decoration: BoxDecoration(
                    color: isNotes
                        ? (selected ? p.accent : p.accentSoft)
                        : (selected ? p.accentSoft : Colors.transparent),
                    borderRadius: BorderRadius.circular(isNotes ? 15 : 12),
                    boxShadow: isNotes && tokens.showShadows
                        ? [
                            BoxShadow(
                              color: p.accent.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: isNotes
                        ? KiwiTabBirdIcon(
                            size: 25,
                            color: selected ? p.onAccent : p.accent,
                          )
                        : Icon(tab.icon, size: 22, color: fg),
                  ),
                ),
                if (showDue)
                  Positioned(
                    right: -1,
                    top: -1,
                    child: Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: const Color(0xFFB4544A),
                        shape: BoxShape.circle,
                        border: Border.all(color: p.surface, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            if (!tokens.minimal)
              Text(
                tab.label == 'Напоминания' ? 'Напомин.' : tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontSize: 9.5,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
