import 'package:flutter/widgets.dart';

import '../models/models.dart';
import 'widget_service_stub.dart'
    if (dart.library.io) 'widget_service_native.dart'
    as impl;

class WidgetService {
  static bool get isSupported => impl.isSupported;

  static Future<bool> install({
    required WidgetConfig config,
    required List<WidgetLine> lines,
    required int count,
    BuildContext? context,
  }) => impl.install(
    config: config,
    lines: lines,
    count: count,
    context: context,
  );

  static Future<void> remove(WidgetKind kind) => impl.remove(kind);
}
