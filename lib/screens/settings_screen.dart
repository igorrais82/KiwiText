import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/notification_service.dart';
import '../services/widget_service.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/common.dart';
import '../widgets/kiwi_logo.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.settings;
    final p = KiwiPalette.of(s);
    final tokens = UiTokens(s.style, p);
    final theme = Theme.of(context);
    final desktop = MediaQuery.sizeOf(context).width >= 1100;

    final styleSection = _Section(
      title: 'Стиль интерфейса',
      subtitle: 'Один и тот же KiwiText — четыре характера.',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 760 ? 4 : 2;
          final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final style in UiStyle.values)
                SizedBox(
                  width: width,
                  child: _StyleCard(
                    style: style,
                    selected: s.style == style,
                    onTap: () => app.setStyle(style),
                  ),
                ),
            ],
          );
        },
      ),
    );

    final textSection = _Section(
      title: 'Текст',
      subtitle: 'Размер и шрифт по умолчанию — под твои глаза.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Размер текста', style: theme.textTheme.titleSmall),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${(s.textScale * 100).round()}%',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          Slider(
            value: s.textScale,
            min: 0.85,
            max: 1.4,
            divisions: 11,
            label: '${(s.textScale * 100).round()}%',
            onChanged: app.setTextScale,
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surfaceAlt.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(tokens.radius * 0.7),
              border: Border.all(color: p.outline.withValues(alpha: 0.6)),
            ),
            child: Text(
              'Киви любит, когда текст читается легко. Попробуй размер 110%.',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'Literata',
                height: 1.55,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text('Шрифт новых заметок', style: theme.textTheme.titleSmall),
          const SizedBox(height: 9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in NoteFont.all)
                ChoiceChip(
                  selected: s.defaultNoteFont == f.id,
                  onSelected: (_) => app.setDefaultNoteFont(f.id),
                  label: Text(
                    f.label,
                    style: TextStyle(
                      fontFamily: f.family,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    final appearanceSection = _Section(
      title: 'Цвет и атмосфера',
      subtitle:
          'Акцент меняет настроение всего приложения: от киви до лаванды.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Акцент', style: theme.textTheme.titleSmall),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (var i = 0; i < kAccentColors.length; i++)
                Tooltip(
                  message: kAccentNames[i],
                  child: GestureDetector(
                    onTap: () => app.setAccent(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Color(kAccentColors[i]),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: s.accentIndex == i
                              ? p.ink
                              : Colors.black.withValues(alpha: 0.1),
                          width: s.accentIndex == i ? 2.5 : 1,
                        ),
                        boxShadow: s.accentIndex == i
                            ? [
                                BoxShadow(
                                  color: Color(kAccentColors[i])
                                      .withValues(alpha: 0.45),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      child: s.accentIndex == i
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 20,
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(
              color: p.surfaceAlt.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(tokens.radius * 0.7),
            ),
            child: Column(
              children: [
                KiwiSwitchRow(
                  title: 'Тёмная тема',
                  subtitle: 'Почти чёрный фон и мягкие пастельные акценты',
                  value: s.dark,
                  onChanged: app.setDark,
                  icon: Icon(
                    s.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    size: 19,
                  ),
                ),
                Divider(color: p.outline.withValues(alpha: 0.5), height: 1),
                KiwiSwitchRow(
                  title: 'Анимации',
                  subtitle: 'Дрожание заметок, плавные переходы и мягкие тени',
                  value: s.animations,
                  onChanged: app.setAnimations,
                  icon: const Icon(Icons.spa_outlined, size: 19),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final notificationsSection = _Section(
      title: 'Уведомления',
      subtitle: 'Настоящие системные напоминания. На Android разреши уведомления и точные будильники.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () async {
                await NotificationService.instance.showTest();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Если уведомление не появилось — проверь разрешения в настройках Android',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.notifications_active_outlined, size: 19),
              label: const Text('Проверить уведомление'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () async {
                await NotificationService.instance.requestExactPermissions();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Разреши «Будильники и напоминания» и полноэкранные уведомления',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.alarm_on_rounded, size: 19),
              label: const Text('Разрешить точные будильники'),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Напоминания ставятся в системный планировщик: они придут, даже если приложение закрыто. '
            'Режим «Будильник» дополнительно включает экран.',
            style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
          ),
        ],
      ),
    );

    final dataSection = _Section(
      title: 'Данные',
      subtitle: 'Всё хранится только на этом устройстве.',
      child: Column(
        children: [
          _DataRow(
            icon: Icons.restore_rounded,
            title: 'Вернуть демо-заметки',
            subtitle: 'Заполнить приложение примерами заново',
            onTap: () => _restore(context),
          ),
          Divider(color: p.outline.withValues(alpha: 0.5), height: 1),
          _DataRow(
            icon: Icons.delete_sweep_outlined,
            title: 'Очистить всё',
            subtitle: 'Удалить заметки, тексты и напоминания',
            danger: true,
            onTap: () => _clear(context),
          ),
        ],
      ),
    );

    final widgetsSection = _Section(
      title: 'Виджеты',
      subtitle:
          'Один виджет на вкладку. Добавляйте кнопкой-виджетом рядом с плюсом.',
      child: Column(
        children: [
          for (var i = 0; i < WidgetKind.values.length; i++) ...[
            if (i > 0)
              Divider(color: p.outline.withValues(alpha: 0.5), height: 1),
            _WidgetRow(
              kind: WidgetKind.values[i],
              config: app.widgetForKind(WidgetKind.values[i]),
              onDelete: (config) =>
                  _deleteWidget(context, WidgetKind.values[i], config),
            ),
          ],
        ],
      ),
    );

    final aboutSection = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.glass
            ? (p.dark
                  ? Colors.white.withValues(alpha: 0.055)
                  : Colors.white.withValues(alpha: 0.50))
            : p.surface,
        borderRadius: BorderRadius.circular(tokens.radius + 2),
        border: Border.all(
          color: tokens.glass
              ? Colors.white.withValues(alpha: p.dark ? 0.18 : 0.82)
              : p.outline.withValues(alpha: 0.65),
        ),
        boxShadow: tokens.showShadows
            ? [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: tokens.glass
                        ? (p.dark ? 0.30 : 0.14)
                        : (p.dark ? 0.2 : 0.05),
                  ),
                  blurRadius: tokens.glass ? 26 : 18,
                  offset: Offset(0, tokens.glass ? 12 : 6),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const KiwiWordmark(height: 48),
          const SizedBox(height: 14),
          Text(
            'Очень удобное и интуитивно простое приложение: смесь заметок, '
            'текстового редактора и напоминаний. Сделано вокруг одной идеи — '
            'писать должно быть тихо и приятно.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: p.muted,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              KiwiTag(
                label: 'версия 1.1.0',
                icon: Icon(Icons.info_outline_rounded),
              ),
              KiwiTag(
                label: 'Android + Windows',
                icon: Icon(Icons.devices_rounded),
              ),
              KiwiTag(label: 'RuStore', icon: Icon(Icons.storefront_outlined)),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'KiwiText · полезные инструменты · 2026',
            style: theme.textTheme.labelSmall?.copyWith(color: p.muted),
          ),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: tokens.pageInsets,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KiwiPageHeader(
            title: 'Настройки',
            subtitle: tokens.minimal
                ? null
                : 'Подстрой KiwiText под себя — вплоть до текстуры доски.',
            eyebrow: tokens.minimal ? null : 'KiwiText · настройки',
            actions: [
              KiwiTag(
                label: s.style.shortLabel,
                icon: const Icon(Icons.auto_awesome_rounded),
              ),
            ],
          ),
          if (desktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 6,
                  child: Column(
                    children: [
                      styleSection,
                      const SizedBox(height: 16),
                      textSection,
                      const SizedBox(height: 16),
                      appearanceSection,
                      const SizedBox(height: 16),
                      notificationsSection,
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 5,
                  child: Column(
                    children: [
                      dataSection,
                      const SizedBox(height: 16),
                      widgetsSection,
                      const SizedBox(height: 16),
                      aboutSection,
                    ],
                  ),
                ),
              ],
            )
          else ...[
            styleSection,
            const SizedBox(height: 16),
            textSection,
            const SizedBox(height: 16),
            appearanceSection,
            const SizedBox(height: 16),
            notificationsSection,
            const SizedBox(height: 16),
            dataSection,
            const SizedBox(height: 16),
            widgetsSection,
            const SizedBox(height: 16),
            aboutSection,
          ],
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Future<void> _deleteWidget(
    BuildContext context,
    WidgetKind kind,
    WidgetConfig config,
  ) async {
    final ok = await KiwiConfirmDialog.show(
      context,
      title: 'Удалить виджет?',
      message:
          'Виджет «${kind.label}» исчезнет из приложения. '
          'С домашнего экрана его можно убрать вручную.',
    );
    if (!ok || !context.mounted) return;
    AppScope.of(context).deleteWidget(config.id);
    await WidgetService.remove(kind);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Виджет «${kind.label}» удалён')));
  }

  Future<void> _restore(BuildContext context) async {
    final ok = await KiwiConfirmDialog.show(
      context,
      title: 'Вернуть демо-данные?',
      message:
          'Текущие заметки, тексты и напоминания будут заменены примерами.',
      confirmLabel: 'Вернуть',
      danger: false,
    );
    if (!ok || !context.mounted) return;
    AppScope.of(context).restoreDemo();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Демо-данные восстановлены')));
  }

  Future<void> _clear(BuildContext context) async {
    final ok = await KiwiConfirmDialog.show(
      context,
      title: 'Очистить всё?',
      message: 'Заметки, тексты и напоминания будут удалены без возможности восстановления.',
      confirmLabel: 'Удалить всё',
    );
    if (!ok || !context.mounted) return;
    AppScope.of(context).clearEverything();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Все данные очищены')));
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(app.settings.style, p);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.glass
            ? (p.dark
                  ? Colors.white.withValues(alpha: 0.055)
                  : Colors.white.withValues(alpha: 0.50))
            : p.surface,
        borderRadius: BorderRadius.circular(tokens.radius + 2),
        border: Border.all(
          color: tokens.glass
              ? Colors.white.withValues(alpha: p.dark ? 0.18 : 0.82)
              : p.outline.withValues(alpha: 0.65),
        ),
        boxShadow: tokens.showShadows
            ? [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: tokens.glass
                        ? (p.dark ? 0.30 : 0.14)
                        : (p.dark ? 0.2 : 0.05),
                  ),
                  blurRadius: tokens.glass ? 26 : 18,
                  offset: Offset(0, tokens.glass ? 12 : 6),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: tokens.titleStyle(context)),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _StyleCard extends StatelessWidget {
  const _StyleCard({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  final UiStyle style;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final theme = Theme.of(context);
    final tokens = UiTokens(style, p);

    return InkWell(
      borderRadius: BorderRadius.circular(tokens.radius),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: tokens.glass
              ? (selected
                    ? p.accent.withValues(alpha: 0.20)
                    : Colors.white.withValues(alpha: p.dark ? 0.055 : 0.50))
              : (selected
                    ? p.accentSoft
                    : p.surfaceAlt.withValues(alpha: 0.35)),
          borderRadius: BorderRadius.circular(tokens.radius),
          border: Border.all(
            color: tokens.glass
                ? Colors.white.withValues(alpha: p.dark ? 0.20 : 0.75)
                : (selected ? p.accent : p.outline.withValues(alpha: 0.7)),
            width: selected ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StylePreview(style: style),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: Text(
                    style.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                      height: 1.15,
                    ),
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, size: 16, color: p.accent),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              style.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.muted,
                fontSize: 10,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiquidStylePreview extends StatelessWidget {
  const _LiquidStylePreview({required this.palette});

  final KiwiPalette palette;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(p.accent, Colors.black, p.dark ? 0.25 : 0.0)!,
              Color.lerp(p.accent, p.surface, 0.55)!,
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -20,
              right: -10,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.18),
                ),
              ),
            ),
            Positioned(left: 8, top: 8, child: _miniGlass(40, 46, 12)),
            Positioned(left: 54, top: 14, child: _miniGlass(30, 36, 10)),
            Positioned(
              left: 8,
              right: 8,
              bottom: 7,
              child: Container(
                height: 8,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.30),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniGlass(double width, double height, double radius) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withValues(alpha: 0.50)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
    );
  }
}

class _StylePreview extends StatelessWidget {
  const _StylePreview({required this.style});

  final UiStyle style;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(style, p);
    if (tokens.glass) return _LiquidStylePreview(palette: p);
    final bg = tokens.realistic ? p.cork : p.background;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 70,
        color: bg,
        child: Padding(
          padding: EdgeInsets.all(tokens.realistic ? 8 : 7),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < (tokens.minimal ? 3 : 2); i++) ...[
                if (i > 0) SizedBox(width: tokens.minimal ? 4 : 6),
                Expanded(
                  flex: i == 0 ? 3 : 2,
                  child: Transform.rotate(
                    angle: tokens.realistic ? (i - 0.5) * 0.06 : 0,
                    child: Container(
                      height: tokens.realistic
                          ? 52
                          : (tokens.minimal ? 26 : (tokens.detailed ? 54 : 42)),
                      decoration: BoxDecoration(
                        color: Color(
                          kNoteColors[i + (tokens.realistic ? 1 : 3)],
                        ),
                        borderRadius: BorderRadius.circular(
                          tokens.realistic ? 1 : 5,
                        ),
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.06),
                        ),
                        boxShadow: tokens.showShadows
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: tokens.realistic ? 0.22 : 0.06,
                                  ),
                                  blurRadius: tokens.realistic ? 6 : 3,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      child: tokens.minimal
                          ? null
                          : Padding(
                              padding: const EdgeInsets.all(5),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    height: 3,
                                    width: 20,
                                    color: Colors.black.withValues(alpha: 0.22),
                                  ),
                                  const SizedBox(height: 3),
                                  for (
                                    var line = 0;
                                    line < (tokens.detailed ? 4 : 2);
                                    line++
                                  ) ...[
                                    Container(
                                      height: 2,
                                      width: line.isEven ? 18.0 : 13.0,
                                      color: Colors.black.withValues(
                                        alpha: 0.12,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                  ],
                                  if (tokens.detailed) ...[
                                    const Spacer(),
                                    Container(
                                      height: 3,
                                      width: 10,
                                      decoration: BoxDecoration(
                                        color: p.accent.withValues(alpha: 0.5),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                    ),
                  ),
                ),
              ],
              if (!tokens.minimal) ...[
                const Spacer(),
                Container(
                  width: 3,
                  height: 50,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WidgetRow extends StatelessWidget {
  const _WidgetRow({
    required this.kind,
    required this.config,
    required this.onDelete,
  });

  final WidgetKind kind;
  final WidgetConfig? config;
  final ValueChanged<WidgetConfig> onDelete;

  @override
  Widget build(BuildContext context) {
    final p = KiwiPalette.of(AppScope.of(context).settings);
    final theme = Theme.of(context);
    final has = config != null;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: has ? p.accentSoft : p.surfaceAlt.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              Icons.widgets_outlined,
              size: 19,
              color: has ? p.accent : p.muted,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kind.label, style: theme.textTheme.titleSmall),
                Text(
                  has ? config!.title : 'Не добавлен',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: has ? p.muted : p.muted.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          if (has)
            IconButton(
              tooltip: 'Удалить виджет',
              onPressed: () => onDelete(config!),
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
              color: const Color(0xFFB4544A),
            ),
        ],
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final p = KiwiPalette.of(AppScope.of(context).settings);
    final theme = Theme.of(context);
    final color = danger ? const Color(0xFFB4544A) : p.ink;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color.withValues(alpha: 0.8)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(color: color),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: p.muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: color.withValues(alpha: 0.35),
            ),
          ],
        ),
      ),
    );
  }
}
