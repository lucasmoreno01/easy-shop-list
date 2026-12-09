import 'package:flutter_riverpod/flutter_riverpod.dart';

final deletedListsRefreshProvider =
    NotifierProvider<DeletedListsRefresh, int>(DeletedListsRefresh.new);

class DeletedListsRefresh extends Notifier<int> {
  @override
  int build() => 0;

  void refresh() => state++;
}
