import 'package:flutter/widgets.dart';

import '../models/models.dart';

bool get isSupported => false;

Future<bool> install({
  required WidgetConfig config,
  required List<WidgetLine> lines,
  required int count,
  BuildContext? context,
}) async => false;

Future<void> remove(WidgetKind kind) async {}
