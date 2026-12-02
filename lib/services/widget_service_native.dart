import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';

import '../models/models.dart';
import '../widgets/widget_preview_card.dart';

bool get isSupported => Platform.isAndroid;

String _provider(WidgetKind kind) => switch (kind) {
  WidgetKind.notes => 'NotesWidgetProvider',
  WidgetKind.texts => 'TextsWidgetProvider',
  WidgetKind.reminders => 'RemindersWidgetProvider',
};

String _qualified(WidgetKind kind) => 'ru.kiwitext.app.${_provider(kind)}';

String _countLabel(WidgetKind kind) => switch (kind) {
  WidgetKind.notes => 'заметок',
  WidgetKind.texts => 'текстов',
  WidgetKind.reminders => 'напоминаний',
};

Future<bool> install({
  required WidgetConfig config,
  required List<WidgetLine> lines,
  required int count,
  BuildContext? context,
}) async {
  if (!isSupported) return false;
  final kind = config.kind;
  final imageKey = '${kind.name}_widget_image';
  try {
    if (context != null) {
      await _precache(context, config);
    }
    await HomeWidget.renderFlutterWidget(
      WidgetPreviewCard(config: config, lines: lines, count: count),
      key: imageKey,
      logicalSize: const Size(300, 180),
      pixelRatio: 2.0,
    );
    WidgetLine? selected;
    for (final line in lines) {
      if (line.id == config.itemId) {
        selected = line;
        break;
      }
    }
    selected ??= lines.isEmpty ? null : lines.first;
    await HomeWidget.saveWidgetData<String>(
      '${kind.name}_widget_title',
      config.title,
    );
    await HomeWidget.saveWidgetData<String>(
      '${kind.name}_widget_subtitle',
      selected == null
          ? '$count ${_countLabel(kind)}'
          : [
              if (selected.title.trim().isNotEmpty) selected.title.trim(),
              if (selected.subtitle.trim().isNotEmpty) selected.subtitle.trim(),
            ].join(' · '),
    );
    await HomeWidget.updateWidget(qualifiedAndroidName: _qualified(kind));
    try {
      final supported = await HomeWidget.isRequestPinWidgetSupported();
      if (supported == true) {
        await HomeWidget.requestPinWidget(
          qualifiedAndroidName: _qualified(kind),
        );
      }
    } catch (_) {
      // Лончер может не поддерживать закрепление — виджет уже обновлён.
    }
    return true;
  } catch (_) {
    return false;
  }
}

Future<void> remove(WidgetKind kind) async {
  if (!isSupported) return;
  await HomeWidget.saveWidgetData<String>('${kind.name}_widget_image', null);
  await HomeWidget.saveWidgetData<String>('${kind.name}_widget_title', null);
  await HomeWidget.saveWidgetData<String>('${kind.name}_widget_subtitle', null);
  await HomeWidget.updateWidget(qualifiedAndroidName: _qualified(kind));
}

Future<void> _precache(BuildContext context, WidgetConfig config) async {
  ImageProvider? provider;
  if (config.isCustomImage) {
    try {
      provider = MemoryImage(base64Decode(config.imageData!));
    } catch (_) {
      return;
    }
  } else if (config.imageId == 'icon') {
    provider = const AssetImage('assets/images/kiwi_icon.png');
  } else if (config.imageId == 'kiwi') {
    provider = const AssetImage('assets/images/kiwi_badge.png');
  }
  if (provider == null) return;
  try {
    await precacheImage(provider, context);
  } catch (_) {}
}
