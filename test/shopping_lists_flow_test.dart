import 'package:easy_shop_list/core/storage/local_storage.dart';
import 'package:easy_shop_list/core/theme/app_theme.dart';
import 'package:easy_shop_list/features/list_details/list_items_view_model.dart';
import 'package:easy_shop_list/features/list_details/models/list_items_model.dart';
import 'package:easy_shop_list/features/list_details/repositories/list_items_repository.dart';
import 'package:easy_shop_list/features/list_items/models/my_lists_model.dart';
import 'package:easy_shop_list/features/list_items/my_lists_view.dart';
import 'package:easy_shop_list/features/list_items/my_lists_view_model.dart';
import 'package:easy_shop_list/features/list_items/repositories/my_list_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MyListsRepository listsRepository;
  late ListItemsRepository itemsRepository;

  setUp(() {
    final storage = _MemoryStorage();
    listsRepository = MyListsRepository(storage);
    itemsRepository = ListItemsRepository(storage);
  });

  Future<void> openApp(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          myListsRepositoryProvider.overrideWithValue(listsRepository),
          listItemsRepositoryProvider.overrideWithValue(itemsRepository),
        ],
        child: MaterialApp(theme: AppTheme.light, home: const MyListsView()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renomeia e salva a lista mantendo o id e os itens', (
    tester,
  ) async {
    await listsRepository.saveLists([ListModel(id: 'a', name: 'Mercado')]);
    await itemsRepository.saveItems('a', [
      const ListItemsModel(id: 'leite', name: 'Leite', qtdItens: 2, price: 5),
    ]);
    await openApp(tester);

    await tester.tap(find.byTooltip('Renomear lista'));
    await tester.pumpAndSettle();
    final field = find.byType(TextFormField);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      'Mercado',
    );

    await tester.enterText(field, '   ');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Informe um nome para a lista'), findsOneWidget);

    await tester.enterText(field, '  Compras da semana  ');
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.text('Compras da semana'), findsOneWidget);
    final saved = (await listsRepository.getLists()).single;
    expect(saved.id, 'a');
    expect(saved.name, 'Compras da semana');

    await tester.tap(find.text('Compras da semana'));
    await tester.pumpAndSettle();
    expect(find.text('Leite'), findsOneWidget);
    expect(find.text('R\$ 10,00'), findsOneWidget);
  });

  testWidgets('mostra a orientação enquanto a lista está vazia', (
    tester,
  ) async {
    await listsRepository.saveLists([ListModel(id: 'a', name: 'Mercado')]);
    await openApp(tester);

    await tester.tap(find.text('Mercado'));
    await tester.pumpAndSettle();
    final emptyState = find.text('Nenhum item na lista ainda');
    expect(emptyState, findsOneWidget);

    await tester.tap(find.text('Adicionar item à lista'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Banana');
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    expect(find.text('Banana'), findsOneWidget);
    expect(emptyState, findsNothing);
  });
}

class _MemoryStorage implements LocalStorageService {
  final _data = <String, List<Map<String, dynamic>>>{};

  @override
  Future<List<Map<String, dynamic>>> getList(String key) async =>
      _data[key] ?? [];

  @override
  Future<void> saveList(String key, List<Map<String, dynamic>> data) async {
    _data[key] = data;
  }

  @override
  Future<void> remove(String key) async {
    _data.remove(key);
  }
}
