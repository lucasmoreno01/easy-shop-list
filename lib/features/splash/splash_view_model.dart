import 'dart:async';

import 'package:easy_shop_list/features/list_items/my_lists_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final splashViewModelProvider = NotifierProvider<SplashViewModel, bool>(
  SplashViewModel.new,
);

class SplashViewModel extends Notifier<bool> {
  bool _started = false;

  @override
  bool build() => false;

  Future<void> start() async {
    if (_started) return;
    _started = true;

    final listsReady = ref
        .read(myListsViewModelProvider.future)
        .then<void>((_) {}, onError: (Object _, StackTrace _) {});

    await Future.wait([
      Future<void>.delayed(const Duration(seconds: 2)),
      listsReady,
    ]);

    if (!ref.mounted) return;
    state = true;
  }
}
