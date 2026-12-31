import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:klikmeja/main.dart';
import 'package:klikmeja/models/models.dart';
import 'package:klikmeja/routing/app_router.dart';
import 'package:klikmeja/screens/insights_screen.dart';
import 'package:klikmeja/screens/tables_screen.dart';
import 'package:klikmeja/state/app_state.dart';
import 'package:klikmeja/widgets/common_widgets.dart';
import 'package:klikmeja/widgets/loading_widgets.dart';

Future<void> _scrollAiHistory(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.drag(
      find.byType(ListView).first,
      const Offset(0, -450),
    );
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('KlikMeja opens with the owner login', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('KlikMeja'), findsOneWidget);
    expect(find.text('Owner'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets('Choosing the staff role opens the staff dashboard', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    await tester.tap(find.text('Karyawan'));
    await tester.ensureVisible(find.text('Masuk'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Halo, Dimas'), findsOneWidget);
    expect(find.text('Pesanan aktif'), findsOneWidget);
  });

  testWidgets('Owner can advance an order from payment to the kitchen queue', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MyApp());
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Selamat malam, Bagas'), findsOneWidget);
    await tester.tap(find.text('Pesanan').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('#A-014'));
    await tester.pumpAndSettle();
    expect(find.text('Konfirmasi Pembayaran Tunai'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi Pembayaran Tunai'));
    await tester.pumpAndSettle();
    expect(find.text('Mulai Proses'), findsOneWidget);
  });

  testWidgets(
    'signup confirmation screen keeps the email and returns to login',
    (tester) async {
      final state = AppState()
        ..verificationEmail = 'owner@example.test'
        ..screen = AppScreen.emailVerification;
      await tester.pumpWidget(
        MaterialApp(
          home: AnimatedBuilder(
            animation: state,
            builder: (_, _) => AppRouter(state: state),
          ),
        ),
      );

      expect(find.textContaining('owner@example.test'), findsOneWidget);
      await tester.tap(find.text('Kembali ke halaman masuk'));
      await tester.pumpAndSettle();
      expect(state.screen, AppScreen.login);
      expect(find.text('Masuk'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      state.dispose();
    },
  );

  testWidgets('table QR dialog lays out without intrinsic sizing errors', (
    tester,
  ) async {
    final state = AppState();
    state.restaurantTables.add(
      const RestaurantTable(
        id: 'table-1',
        name: 'Meja 1',
        qrToken: 'table-token',
      ),
    );
    await tester.pumpWidget(MaterialApp(home: TablesScreen(state: state)));

    await tester.tap(find.text('Meja 1'));
    await tester.pumpAndSettle();

    expect(find.text('QR Meja 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('order summary displays its menu photo', (tester) async {
    const order = RestaurantOrder(
      id: 'order-1',
      table: 'Meja 1',
      customer: 'Nadia',
      time: '12:00',
      total: 28000,
      payment: 'Tunai',
      status: OrderStatus.processing,
      lines: [
        OrderLine(
          name: 'Nasi Goreng Kampung',
          quantity: 1,
          price: 28000,
          image: 'assets/images/nasi-goreng.jpg',
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderSummaryCard(order: order, onTap: () {}),
        ),
      ),
    );

    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/images/nasi-goreng.jpg',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('AI conversation formats Markdown as readable text', (
    tester,
  ) async {
    final state = AppState();
    final turn = AiConversation(
      id: 'ai-turn-1',
      prompt: 'Buat ide bundling menu',
      createdAt: DateTime(2026, 12, 29),
      answer: '## Rekomendasi\n\n- **Nasi Goreng** + Es Teh',
      model: 'example/free-model',
    );
    state.aiSessions.add(
      AiChatSession(
        id: 'ai-session-1',
        title: turn.prompt,
        createdAt: turn.createdAt,
        updatedAt: turn.createdAt,
        turns: [turn],
      ),
    );
    state.aiActiveSessionId = 'ai-session-1';

    await tester.pumpWidget(
      MaterialApp(
        home: AiResultScreen(state: state, screen: AppScreen.aiSales),
      ),
    );
    await tester.pumpAndSettle();

    final renderedText = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((widget) => widget.text.toPlainText())
        .join(' ');
    expect(renderedText, contains('Rekomendasi'));
    expect(renderedText, contains('Nasi Goreng'));
    expect(renderedText, isNot(contains('**')));
    expect(renderedText, isNot(contains('OpenRouter')));
    expect(renderedText, isNot(contains('Model:')));
    expect(renderedText, isNot(contains('example/free-model')));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('AI tab shows tidy quota and grouped chat history', (
    tester,
  ) async {
    final state = AppState();
    state.aiUsageLimit = 50;
    state.aiUsageRemaining = 47;
    state.aiCurrentModel = 'example/free-model';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 14, 30);
    state.aiSessions.addAll([
      AiChatSession(
        id: 'session-today',
        title: 'Analisis penjualan 30 hari terakhir',
        createdAt: today,
        updatedAt: today,
        turns: [
          AiConversation(
            id: 'turn-1',
            prompt: 'Analisis penjualan 30 hari terakhir',
            createdAt: today,
            answer: '## Ringkasan\n\nOmzet Rp174.000',
            model: 'example/free-model',
          ),
        ],
      ),
      AiChatSession(
        id: 'session-yesterday',
        title: 'Buat ide bundling menu',
        createdAt: today.subtract(const Duration(days: 1)),
        updatedAt: today.subtract(const Duration(days: 1)),
        turns: [
          AiConversation(
            id: 'turn-2',
            prompt: 'Buat ide bundling menu',
            createdAt: today.subtract(const Duration(days: 1)),
            answer: 'Combo Es Teh Manis + Ayam Bakar Madu',
          ),
        ],
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: AnimatedBuilder(
          animation: state,
          builder: (context, _) => AiScreen(state: state),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KlikMeja AI'), findsWidgets);
    expect(find.textContaining('Hai,'), findsOneWidget);
    expect(find.text('Coba tanyakan'), findsWidgets);
    expect(find.text('Kuota harian'), findsOneWidget);
    expect(find.text('47 / 50'), findsOneWidget);
    expect(
      find.text('Permintaan tersisa · direset setiap hari'),
      findsNothing,
    );
    await tester.tap(find.text('Kuota harian'));
    await tester.pumpAndSettle();
    expect(find.text('Detail kuota harian'), findsOneWidget);
    expect(find.text('Tersisa'), findsOneWidget);
    expect(find.text('Terpakai'), findsOneWidget);
    expect(find.text('Batas'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Detail kuota harian'), findsNothing);
    await _scrollAiHistory(tester);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('Kemarin'), findsOneWidget);
    expect(find.text('Hapus semua'), findsOneWidget);
    expect(find.byTooltip('Hapus percakapan'), findsNWidgets(2));

    final renderedText = tester
        .widgetList<RichText>(find.byType(RichText))
        .map((widget) => widget.text.toPlainText())
        .join(' ');
    expect(renderedText, isNot(contains('OpenRouter')));
    expect(renderedText, isNot(contains('Model:')));
    expect(renderedText, isNot(contains('example/free-model')));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('suggestions and composer open new sessions, follow-ups stay', (
    tester,
  ) async {
    final state = AppState()..screen = AppScreen.ai;
    await tester.pumpWidget(
      MaterialApp(
        home: AnimatedBuilder(
          animation: state,
          builder: (context, _) => AppRouter(state: state),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Analisis penjualan 30 hari terakhir').first);
    await tester.pumpAndSettle();
    expect(state.aiSessions, hasLength(1));
    expect(state.screen, AppScreen.aiSales);
    final firstSessionId = state.aiActiveSessionId;

    await tester.tap(find.byTooltip('Kembali ke KlikMeja AI'));
    await tester.pumpAndSettle();
    expect(state.screen, AppScreen.ai);

    await tester.enterText(
      find.widgetWithText(TextField, 'Tanyakan sesuatu...'),
      'Rangkum ulasan pelanggan',
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(state.aiSessions, hasLength(2));
    expect(state.screen, AppScreen.aiReviews);
    expect(state.aiActiveSessionId, isNot(firstSessionId));

    await tester.enterText(
      find.widgetWithText(TextField, 'Tanyakan lanjutan...'),
      'Apa yang paling sering disebut?',
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(state.aiSessions, hasLength(2));
    expect(state.activeAiSession!.turns, hasLength(2));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('history supports deleting one chat and all chats', (
    tester,
  ) async {
    final state = AppState();
    final now = DateTime(2026, 12, 29, 14, 30);
    state.aiSessions.addAll([
      AiChatSession(
        id: 'session-a',
        title: 'Pertanyaan A',
        createdAt: now,
        updatedAt: now,
        turns: [
          AiConversation(
            id: 'turn-a',
            prompt: 'Pertanyaan A',
            createdAt: now,
            answer: 'Jawaban A',
          ),
        ],
      ),
      AiChatSession(
        id: 'session-b',
        title: 'Pertanyaan B',
        createdAt: now.subtract(const Duration(minutes: 5)),
        updatedAt: now.subtract(const Duration(minutes: 5)),
        turns: [
          AiConversation(
            id: 'turn-b',
            prompt: 'Pertanyaan B',
            createdAt: now,
            answer: 'Jawaban B',
          ),
        ],
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: AnimatedBuilder(
          animation: state,
          builder: (context, _) => AiScreen(state: state),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _scrollAiHistory(tester);
    await tester.tap(find.byTooltip('Hapus percakapan').first);
    await tester.pumpAndSettle();
    expect(find.text('Hapus percakapan?'), findsOneWidget);
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();
    expect(state.aiSessions, hasLength(1));

    await _scrollAiHistory(tester);
    await tester.tap(find.text('Hapus semua'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus semua riwayat?'), findsOneWidget);
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();
    expect(state.aiSessions, isEmpty);
    await tester.drag(find.byType(ListView).first, const Offset(0, 900));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada percakapan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('startup splash replaces login while restoring session', (
    tester,
  ) async {
    final state = AppState()..restoringSession = true;
    await tester.pumpWidget(
      MaterialApp(
        home: AnimatedBuilder(
          animation: state,
          builder: (context, _) => AppRouter(state: state),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(KmStartupSplash), findsOneWidget);
    expect(find.text('Masuk'), findsNothing);
    expect(tester.takeException(), isNull);

    state.restoringSession = false;
    state.navigate(AppScreen.home);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(KmStartupSplash), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    state.dispose();
  });

  testWidgets('custom report skeleton and AI thinking indicator lay out cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                KmReportSkeleton(),
                SizedBox(height: 16),
                KmAiThinkingIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Menghitung...'), findsOneWidget);
    expect(find.text('Membaca data penjualan 30 hari...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'owner dashboard pipeline, compact ledger, and resto utility strip navigate cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp());
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      // No placebo notification bell
      expect(find.byIcon(Icons.notifications_none_rounded), findsNothing);
      // Pipeline stages and compact ledger exist
      expect(find.text('Bayar'), findsOneWidget);
      expect(find.text('Antrean'), findsOneWidget);
      expect(find.text('Diproses'), findsWidgets);
      expect(find.text('Siap'), findsOneWidget);
      expect(find.text('Operasional resto'), findsOneWidget);

      // Tap compact ledger row -> opens OrderDetailScreen directly
      await tester.tap(find.text('#A-014'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Pesanan'), findsOneWidget);
      await tester.tap(find.byTooltip('Kembali'));
      await tester.pumpAndSettle();

      // Back to Beranda -> tap pipeline stage -> navigates to Orders filtered by Diproses
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diproses').first);
      await tester.pumpAndSettle();
      expect(find.text('Pesanan'), findsWidgets);

      // Tap Laporan -> tap contextual AI prompt
      await tester.tap(find.text('Laporan'));
      await tester.pumpAndSettle();
      expect(find.text('Tanya KlikMeja AI'), findsOneWidget);

      // Tap Menu -> filter search and clear
      await tester.tap(find.text('Menu'));
      await tester.pumpAndSettle();
      expect(find.text('Kelola Menu'), findsOneWidget);

      // Back to Beranda -> tap Meja & QR utility shortcut -> back to Profile -> Karyawan
      await tester.tap(find.text('Beranda'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Meja & QR'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Meja & QR'));
      await tester.pumpAndSettle();
      expect(find.text('Meja & QR'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Kelola Karyawan'), findsOneWidget);
      await tester.tap(find.text('Kelola Karyawan'));
      await tester.pumpAndSettle();
      expect(find.text('Kelola Karyawan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'staff dashboard shows role tag, priority hero, pipeline, and deduplicated ledger',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MyApp());
      await tester.tap(find.text('Karyawan'));
      await tester.ensureVisible(find.text('Masuk'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Masuk'));
      await tester.pumpAndSettle();

      expect(find.text('Halo, Dimas'), findsOneWidget);
      expect(find.text('Karyawan'), findsOneWidget);
      expect(find.text('Pesanan aktif'), findsOneWidget);
      expect(find.text('Bayar'), findsOneWidget);
      expect(find.text('Antrean berikutnya'), findsOneWidget);

      // Tapping priority hero opens OrderDetailScreen
      await tester.tap(find.text('Pesanan aktif'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Pesanan'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
