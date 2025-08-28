import 'dart:developer';

import 'package:flutter/widgets.dart';

VoidCallback reanimatorListener(AnimationController controller) {
  return () => postEvent('notifyListeners', {}, stream: 'reanimator');
}
