import 'package:flutter_test/flutter_test.dart';
import 'package:klikmeja/models/models.dart';
import 'package:klikmeja/state/app_state.dart';

void main() {
  late AppState state;

  setUp(() {
    state = AppState();
  });

  test(
    'order status updates flow through the payment and kitchen stages',
    () async {
      state.selectOrder('A-014');
      expect(state.selectedOrder.status, OrderStatus.awaitingPayment);

      await state.updateOrderStatus(OrderStatus.waitingQueue);
      await state.updateOrderStatus(OrderStatus.processing);
      await state.updateOrderStatus(OrderStatus.ready);
      await state.updateOrderStatus(OrderStatus.delivered);

      expect(state.selectedOrder.status, OrderStatus.delivered);
    },
  );

  test('new menu items are saved and can be marked unavailable', () async {
    await state.saveMenu(
      name: 'Sate Ayam',
      category: 'Makanan',
      price: 32000,
      description: 'Sate ayam bumbu kacang.',
      available: true,
    );

    final added = state.menuItems.last;
    expect(added.name, 'Sate Ayam');
    expect(added.price, 32000);

    await state.toggleMenuAvailability(added.id);
    expect(state.menuItems.last.available, isFalse);
  });

  test(
    'employee creation and AI prompts open their corresponding views',
    () async {
      await state.addEmployee(
        name: 'Maya Putri',
        job: 'Waitress',
        shift: 'Shift Siang',
        email: 'maya@klikmeja.id',
        phone: '08123456789',
      );
      expect(state.employees.last.initials, 'MP');
      expect(state.screen, AppScreen.employees);

      state.askAi('Rangkum ulasan pelanggan');
      expect(state.screen, AppScreen.aiReviews);
      expect(state.aiConversations.single.prompt, 'Rangkum ulasan pelanggan');

      state.askAi('Analisis penjualan minggu ini');
      expect(state.screen, AppScreen.aiSales);
      expect(state.aiConversations, hasLength(2));
      expect(state.aiConversations.first.prompt, 'Rangkum ulasan pelanggan');
      expect(
        state.aiConversations.last.prompt,
        'Analisis penjualan minggu ini',
      );

      state.navigate(AppScreen.menu);
      state.navigate(AppScreen.ai);
      expect(state.aiConversations, hasLength(2));
    },
  );

  test(
    'demo table CRUD keeps stable QR identity without backend access',
    () async {
      await state.addTable('Meja Teras');
      final table = state.restaurantTables.single;
      expect(table.name, 'Meja Teras');
      expect(table.qrToken, isNotEmpty);

      await state.renameTable(table.id, 'Meja Balkon');
      expect(state.restaurantTables.single.qrToken, table.qrToken);
      expect(state.restaurantTables.single.name, 'Meja Balkon');

      await state.deleteTable(table.id);
      expect(state.restaurantTables, isEmpty);
    },
  );

  test('AI sessions keep new prompts separate from follow-ups', () {
    state.askAi('Analisis penjualan minggu ini', newSession: true);
    expect(state.aiSessions, hasLength(1));
    final first = state.activeAiSession!;
    expect(first.turns, hasLength(1));

    state.askAi('Menu terlarisnya apa?');
    expect(state.aiSessions, hasLength(1));
    expect(state.activeAiSession!.id, first.id);
    expect(state.activeAiSession!.turns, hasLength(2));

    state.askAi('Rangkum ulasan pelanggan', newSession: true);
    expect(state.aiSessions, hasLength(2));
    expect(state.aiActiveSessionId, isNot(first.id));
    expect(state.screen, AppScreen.aiReviews);
    expect(state.activeAiSession!.turns, hasLength(1));

    state.openAiSession(first.id);
    expect(state.activeAiSession!.id, first.id);
    expect(state.activeAiSession!.turns, hasLength(2));
    expect(state.screen, AppScreen.aiSales);
  });

  test('AI sessions can be deleted individually or all at once', () {
    state.askAi('Analisis penjualan minggu ini', newSession: true);
    state.askAi('Rangkum ulasan pelanggan', newSession: true);
    final activeId = state.aiActiveSessionId!;
    final remainingId = state.aiSessions
        .firstWhere((session) => session.id != activeId)
        .id;

    state.deleteAiSession(activeId);
    expect(state.aiSessions, hasLength(1));
    expect(state.aiSessions.single.id, remainingId);
    expect(state.aiActiveSessionId, isNull);
    expect(state.aiPrompt, isEmpty);
    expect(state.aiAnswer, isNull);
    expect(state.aiError, isNull);
    expect(state.screen, AppScreen.ai);

    state.deleteAllAiHistory();
    expect(state.aiSessions, isEmpty);
    expect(state.aiConversations, isEmpty);
    expect(state.aiPrompt, isEmpty);
  });

  test('retrying a failed AI turn clears its error for a fresh request', () {
    state.askAi('Buat ide bundling menu', newSession: true);
    final session = state.activeAiSession!;
    final turnId = session.turns.single.id;
    session.turns[0] = session.turns[0].copyWith(error: 'Gagal memuat');

    state.retryAiTurn(turnId);
    expect(state.aiError, isNull);
    expect(state.activeAiSession!.turns.single.error, isNull);
    expect(state.activeAiSession!.turns.single.answer, isNotNull);
  });

  test('orders tab splits active and completed orders cleanly', () async {
    expect(state.orderTab, 'Aktif');
    final initialActive = state.activeOrdersCount;
    final initialCompleted = state.completedOrdersCount;

    state.selectOrder('A-014');
    await state.updateOrderStatus(OrderStatus.delivered);

    expect(state.activeOrdersCount, initialActive - 1);
    expect(state.completedOrdersCount, initialCompleted + 1);
    expect(
      state.filteredOrders.any((order) => order.id == 'A-014'),
      isFalse,
    );

    state.setOrderTab('Selesai');
    expect(
      state.filteredOrders.any((order) => order.id == 'A-014'),
      isTrue,
    );

    state.setOrderFilter('Dibatalkan');
    expect(
      state.filteredOrders.every(
        (order) => order.status == OrderStatus.cancelled,
      ),
      isTrue,
    );
  });

  test(
    'demo categories can be added and cannot be removed while in use',
    () async {
      await state.addMenuCategory('Sarapan');
      expect(state.menuCategories, contains('Sarapan'));
      await state.saveMenu(
        name: 'Bubur Ayam',
        category: 'Sarapan',
        price: 18000,
        description: '',
        available: true,
      );

      await expectLater(
        state.deleteMenuCategory('Sarapan'),
        throwsA(isA<StateError>()),
      );
      state.menuItems.removeWhere((item) => item.category == 'Sarapan');
      await state.deleteMenuCategory('Sarapan');
      expect(state.menuCategories, isNot(contains('Sarapan')));
    },
  );
}
