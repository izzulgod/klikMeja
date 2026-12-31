import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({required this.state, super.key});

  final AppState state;

  @override
  Widget build(BuildContext context) => AppScaffold(
    state: state,
    active: AppScreen.home,
    child: RefreshIndicator(
      color: KmColors.orange,
      onRefresh: () async {
        if (!state.hasBackend) return;
        await Future.wait([
          state.refreshData(),
          if (state.canManageRestaurant) state.loadReport(),
        ]);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _topLine(context),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  state.role == UserRole.owner
                      ? state.hasBackend
                            ? 'Halo, ${state.currentUserName ?? 'Owner'}'
                            : 'Selamat malam, Bagas'
                      : 'Halo, ${state.currentUserName ?? (state.hasBackend ? 'tim' : 'Dimas')}',
                  style: kmTitleStyle(size: 25),
                ),
              ),
              if (state.role == UserRole.staff) ...[
                const SizedBox(width: 10),
                KmTag(label: _staffRoleLabel(state)),
              ],
            ],
          ),
          const SizedBox(height: 14),
          if (state.dataError != null) ...[
            _ErrorBanner(
              message: 'Gagal menyegarkan data restoran: ${state.dataError}',
              onRetry: state.hasBackend ? state.refreshData : null,
            ),
            const SizedBox(height: 12),
          ],
          if (state.canOfferDemoData) ...[
            _demoDataCard(context),
            const SizedBox(height: 12),
          ],
          if (state.role == UserRole.owner)
            ..._ownerDashboard(context)
          else
            ..._staffDashboard(context),
        ],
      ),
    ),
  );

  Widget _topLine(BuildContext context) => Row(
    children: [
      Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: KmColors.soft,
          borderRadius: BorderRadius.circular(KmRadii.control),
        ),
        child: const Icon(
          Icons.restaurant_rounded,
          color: KmColors.orangeDark,
          size: 20,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              state.currentRestaurantName ?? 'Warung Senja',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14,
                color: KmColors.ink,
              ),
            ),
            Text(
              state.hasBackend ? _todayDateLabel() : 'Yogyakarta · Buka',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: KmColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
      const SizedBox(width: 8),
      Semantics(
        button: true,
        label: 'Buka profil',
        child: InkWell(
          onTap: () => state.navigate(AppScreen.profile),
          borderRadius: BorderRadius.circular(99),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: CircleAvatar(
              radius: 20,
              backgroundColor: KmColors.espresso,
              backgroundImage: state.currentUserAvatarBytes != null
                  ? MemoryImage(state.currentUserAvatarBytes!)
                  : state.currentUserAvatar != null &&
                        state.currentUserAvatar!.isNotEmpty
                  ? NetworkImage(state.currentUserAvatar!) as ImageProvider
                  : null,
              child:
                  state.currentUserAvatarBytes != null ||
                      (state.currentUserAvatar != null &&
                          state.currentUserAvatar!.isNotEmpty)
                  ? null
                  : Text(
                      _initials(state.currentUserName) ??
                          (state.hasBackend
                              ? 'KM'
                              : state.role == UserRole.owner
                              ? 'BP'
                              : 'DA'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _demoDataCard(BuildContext context) => KmCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Row(
      children: [
        const Icon(
          Icons.restaurant_menu_rounded,
          color: KmColors.orangeDark,
          size: 20,
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Siapkan data awal restoran',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
          ),
        ),
        FilledButton(
          onPressed: state.isSeedingDemoData
              ? null
              : () => _seedDemoData(context),
          style: FilledButton.styleFrom(
            backgroundColor: KmColors.orange,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 38),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(KmRadii.chip),
            ),
          ),
          child: Text(
            state.isSeedingDemoData ? 'Memuat...' : 'Isi data',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );

  Future<void> _seedDemoData(BuildContext context) async {
    try {
      final alreadyLoaded = await state.seedDemoData();
      if (context.mounted) {
        showKmMessage(
          context,
          alreadyLoaded
              ? 'Data restoran sudah disiapkan.'
              : 'Data restoran berhasil disiapkan.',
        );
      }
    } catch (error) {
      if (context.mounted) {
        showKmMessage(context, 'Gagal menyiapkan data: $error');
      }
    }
  }

  List<Widget> _ownerDashboard(BuildContext context) {
    final todayOrders = _todayOrders();
    final confirmedToday = todayOrders
        .where(
          (order) =>
              order.status != OrderStatus.awaitingPayment &&
              order.status != OrderStatus.cancelled,
        )
        .toList();
    final todaySales = state.hasBackend
        ? confirmedToday.fold<int>(0, (total, order) => total + order.total)
        : 2480000;
    final avgToday = confirmedToday.isEmpty
        ? 0
        : (todaySales / confirmedToday.length).round();

    final activeOrders = _activeOrders();
    final ledgerOrders = activeOrders.take(3).toList();
    final availableMenuCount =
        state.menuItems.where((item) => item.available).length;
    final totalMenuCount = state.menuItems.length;
    final tableCount = state.restaurantTables.length;
    final teamCount =
        state.employees.where((e) => !e.invitationPending).length;

    return [
      Material(
        color: KmColors.espresso,
        borderRadius: BorderRadius.circular(KmRadii.card),
        child: InkWell(
          onTap: () => state.navigate(AppScreen.report),
          borderRadius: BorderRadius.circular(KmRadii.card),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'PENJUALAN HARI INI',
                      style: TextStyle(
                        color: KmColors.peach,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Laporan',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.8),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white.withValues(alpha: 0.8),
                      size: 17,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  formatRupiah(todaySales),
                  style: kmTitleStyle(size: 32).copyWith(
                    color: Colors.white,
                    letterSpacing: -0.4,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 5),
                if (!state.hasBackend) ...[
                  const SizedBox(height: 8),
                  const _MiniBarChart(),
                ] else if (confirmedToday.isNotEmpty)
                  Text(
                    '${confirmedToday.length} transaksi · Rata-rata ${formatRupiah(avgToday)}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12,
                    ),
                  )
                else if (todayOrders.isNotEmpty)
                  Text(
                    '${todayOrders.length} pesanan menunggu pembayaran',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12,
                    ),
                  )
                else
                  Text(
                    'Belum ada transaksi terkonfirmasi hari ini',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.68),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      _OrderPipelineStrip(
        orders: state.orders,
        onSelectStage: (filter) {
          state.setOrderTab('Aktif');
          state.setOrderFilter(filter);
          state.navigate(AppScreen.orders);
        },
      ),
      const SizedBox(height: 22),
      _sectionTitle(
        context,
        'Pesanan aktif',
        count: activeOrders.isNotEmpty ? activeOrders.length : null,
        actionLabel: activeOrders.length > 3
            ? 'Lihat semua (${activeOrders.length})'
            : 'Lihat semua',
        onTap: () {
          state.setOrderTab('Aktif');
          state.setOrderFilter('Semua');
          state.navigate(AppScreen.orders);
        },
      ),
      const SizedBox(height: 8),
      _CompactOrderLedger(
        orders: ledgerOrders,
        emptyTitle: 'Tidak ada pesanan aktif',
        emptyDescription:
            'Semua pesanan sudah selesai. Pesanan baru akan tampil di sini.',
        emptyActionLabel: 'Lihat riwayat',
        onEmptyAction: () {
          state.setOrderTab('Selesai');
          state.navigate(AppScreen.orders);
        },
        onTapOrder: state.selectOrder,
      ),
      const SizedBox(height: 22),
      Text('Operasional resto', style: kmTitleStyle(size: 17)),
      const SizedBox(height: 8),
      KmCard(
        padding: EdgeInsets.zero,
        child: IntrinsicHeight(
          child: Row(
            children: [
              _RestoUtilityCell(
                icon: Icons.restaurant_menu_rounded,
                label: 'Menu',
                value: totalMenuCount == 0
                    ? 'Kosong'
                    : '$availableMenuCount/$totalMenuCount aktif',
                onTap: () => state.navigate(AppScreen.menu),
              ),
              const VerticalDivider(width: 1, thickness: 1, color: KmColors.line),
              _RestoUtilityCell(
                icon: Icons.qr_code_2_rounded,
                label: 'Meja & QR',
                value: '$tableCount meja',
                onTap: () => state.navigate(AppScreen.tables),
              ),
              const VerticalDivider(width: 1, thickness: 1, color: KmColors.line),
              _RestoUtilityCell(
                icon: Icons.people_outline_rounded,
                label: 'Karyawan',
                value: '$teamCount orang',
                onTap: () => state.navigate(AppScreen.employees),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  List<Widget> _staffDashboard(BuildContext context) {
    final activeOrders = _activeOrders();
    final priorityOrder = _pickPriorityOrder(activeOrders);
    final remainingActive = priorityOrder == null
        ? const <RestaurantOrder>[]
        : activeOrders
              .where((order) => order.id != priorityOrder.id)
              .take(4)
              .toList();
    final doneCount = state.orders
        .where((o) => o.status == OrderStatus.delivered)
        .length;

    return [
      if (priorityOrder != null)
        _StaffPriorityHero(
          order: priorityOrder,
          onTap: () => state.selectOrder(priorityOrder.id),
        )
      else
        Material(
          color: KmColors.espresso,
          borderRadius: BorderRadius.circular(KmRadii.card),
          child: InkWell(
            onTap: () {
              state.setOrderTab('Selesai');
              state.navigate(AppScreen.orders);
            },
            borderRadius: BorderRadius.circular(KmRadii.card),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 16, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'SHIFT TENANG',
                          style: TextStyle(
                            color: KmColors.peach,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Semua pesanan beres',
                          style: kmTitleStyle(size: 22).copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$doneCount pesanan selesai tercatat',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.72),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.check_circle_outline_rounded,
                    color: KmColors.peach,
                    size: 28,
                  ),
                ],
              ),
            ),
          ),
        ),
      const SizedBox(height: 14),
      _OrderPipelineStrip(
        orders: state.orders,
        onSelectStage: (filter) {
          state.setOrderTab('Aktif');
          state.setOrderFilter(filter);
          state.navigate(AppScreen.orders);
        },
      ),
      const SizedBox(height: 22),
      _sectionTitle(
        context,
        remainingActive.isNotEmpty ? 'Antrean berikutnya' : 'Daftar antrean',
        count: remainingActive.isNotEmpty ? remainingActive.length : null,
        actionLabel: 'Semua pesanan',
        onTap: () {
          state.setOrderTab('Aktif');
          state.setOrderFilter('Semua');
          state.navigate(AppScreen.orders);
        },
      ),
      const SizedBox(height: 8),
      _CompactOrderLedger(
        orders: remainingActive,
        emptyTitle: priorityOrder == null
            ? 'Belum ada pesanan masuk'
            : 'Hanya 1 pesanan aktif',
        emptyDescription: priorityOrder == null
            ? 'Pesanan baru dari meja pelanggan akan muncul otomatis di sini.'
            : 'Pesanan aktif saat ini sudah ditampilkan di kartu prioritas atas.',
        emptyActionLabel: 'Buka tab Pesanan',
        onEmptyAction: () => state.navigate(AppScreen.orders),
        onTapOrder: state.selectOrder,
      ),
    ];
  }

  List<RestaurantOrder> _todayOrders() {
    if (!state.hasBackend) return state.orders;
    final now = DateTime.now();
    return state.orders.where((order) {
      final date = order.createdAt?.toLocal();
      return date != null &&
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day &&
          order.status != OrderStatus.cancelled;
    }).toList();
  }

  List<RestaurantOrder> _activeOrders() => state.orders
      .where(
        (order) =>
            order.status != OrderStatus.delivered &&
            order.status != OrderStatus.cancelled,
      )
      .toList();

  RestaurantOrder? _pickPriorityOrder(List<RestaurantOrder> activeOrders) {
    if (activeOrders.isEmpty) return null;
    const priorityOrder = [
      OrderStatus.ready,
      OrderStatus.awaitingPayment,
      OrderStatus.waitingQueue,
      OrderStatus.processing,
    ];
    for (final status in priorityOrder) {
      for (final order in activeOrders) {
        if (order.status == status) return order;
      }
    }
    return activeOrders.first;
  }

  Widget _sectionTitle(
    BuildContext context,
    String title, {
    int? count,
    required String actionLabel,
    required VoidCallback onTap,
  }) => Row(
    children: [
      Expanded(
        child: Row(
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kmTitleStyle(size: 18),
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 7),
              Text(
                '$count',
                style: const TextStyle(
                  color: KmColors.orangeDark,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(width: 8),
      TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          minimumSize: const Size(0, 36),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: Text(
          actionLabel,
          style: const TextStyle(
            color: KmColors.orangeDark,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

class _StaffPriorityHero extends StatelessWidget {
  const _StaffPriorityHero({required this.order, required this.onTap});

  final RestaurantOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final itemCount = order.lines.fold<int>(0, (sum, l) => sum + l.quantity);
    final actionHint = switch (order.status) {
      OrderStatus.awaitingPayment => 'Konfirmasi bayar',
      OrderStatus.waitingQueue => 'Mulai proses',
      OrderStatus.processing => 'Lanjut proses',
      OrderStatus.ready => 'Antar sekarang',
      _ => 'Buka detail',
    };
    return Material(
      color: KmColors.espresso,
      borderRadius: BorderRadius.circular(KmRadii.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(KmRadii.card),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 17, 16, 17),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'Pesanan aktif',
                    style: TextStyle(
                      color: KmColors.peach,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    order.status.label,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '#${order.displayNumber ?? order.id} · ${order.table}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kmTitleStyle(size: 24).copyWith(color: Colors.white),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '$itemCount item · ${order.payment} · ${formatRupiah(order.total)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        actionHint,
                        style: const TextStyle(
                          color: KmColors.peach,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: KmColors.peach,
                        size: 17,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderPipelineStrip extends StatelessWidget {
  const _OrderPipelineStrip({
    required this.orders,
    required this.onSelectStage,
  });

  final List<RestaurantOrder> orders;
  final ValueChanged<String> onSelectStage;

  @override
  Widget build(BuildContext context) {
    final stages = [
      (
        'Bayar',
        'Bayar',
        orders.where((o) => o.status == OrderStatus.awaitingPayment).length,
        statusColor(OrderStatus.awaitingPayment),
      ),
      (
        'Antrean',
        'Antrean',
        orders.where((o) => o.status == OrderStatus.waitingQueue).length,
        statusColor(OrderStatus.waitingQueue),
      ),
      (
        'Diproses',
        'Diproses',
        orders.where((o) => o.status == OrderStatus.processing).length,
        statusColor(OrderStatus.processing),
      ),
      (
        'Siap',
        'Siap',
        orders.where((o) => o.status == OrderStatus.ready).length,
        statusColor(OrderStatus.ready),
      ),
    ];

    return KmCard(
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < stages.length; i++) ...[
              if (i > 0)
                const VerticalDivider(
                  width: 1,
                  thickness: 1,
                  color: KmColors.line,
                ),
              Expanded(
                child: InkWell(
                  onTap: () => onSelectStage(stages[i].$2),
                  borderRadius: BorderRadius.horizontal(
                    left: i == 0
                        ? const Radius.circular(KmRadii.card)
                        : Radius.zero,
                    right: i == stages.length - 1
                        ? const Radius.circular(KmRadii.card)
                        : Radius.zero,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 4,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${stages[i].$3}',
                          style: kmTitleStyle(size: 21).copyWith(
                            color: stages[i].$3 > 0
                                ? stages[i].$4
                                : KmColors.muted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stages[i].$1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: KmColors.muted,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompactOrderLedger extends StatelessWidget {
  const _CompactOrderLedger({
    required this.orders,
    required this.emptyTitle,
    required this.emptyDescription,
    required this.emptyActionLabel,
    required this.onEmptyAction,
    required this.onTapOrder,
  });

  final List<RestaurantOrder> orders;
  final String emptyTitle;
  final String emptyDescription;
  final String emptyActionLabel;
  final VoidCallback onEmptyAction;
  final ValueChanged<String> onTapOrder;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return KmCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            const Icon(
              Icons.task_alt_rounded,
              color: KmColors.muted,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    emptyTitle,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: KmColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    emptyDescription,
                    style: const TextStyle(
                      fontSize: 12,
                      color: KmColors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: onEmptyAction,
              style: TextButton.styleFrom(
                foregroundColor: KmColors.orangeDark,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                minimumSize: const Size(0, 40),
              ),
              child: Text(
                emptyActionLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return KmCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < orders.length; i++) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, color: KmColors.line),
            _CompactOrderRow(
              order: orders[i],
              isFirst: i == 0,
              isLast: i == orders.length - 1,
              onTap: () => onTapOrder(orders[i].id),
            ),
          ],
        ],
      ),
    );
  }
}

class _CompactOrderRow extends StatelessWidget {
  const _CompactOrderRow({
    required this.order,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final RestaurantOrder order;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final itemCount = order.lines.fold<int>(0, (sum, l) => sum + l.quantity);
    final payColor = paymentMethodColor(order.payment);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        top: isFirst ? const Radius.circular(KmRadii.card) : Radius.zero,
        bottom: isLast ? const Radius.circular(KmRadii.card) : Radius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '#${order.displayNumber ?? order.id}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: KmColors.ink,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${order.table} · ${formatOrderTimeLabel(order.createdAt, order.time)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: KmColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Flexible(child: OrderStatusPill(status: order.status)),
                      if (itemCount > 0) ...[
                        const Text(
                          ' · ',
                          style: TextStyle(
                            color: KmColors.muted,
                            fontSize: 11.5,
                          ),
                        ),
                        Text(
                          '$itemCount item',
                          style: const TextStyle(
                            color: KmColors.muted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(
                        text: 'Rp ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: KmColors.muted,
                        ),
                      ),
                      TextSpan(
                        text: formatRupiahDigits(order.total),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: KmColors.ink,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      paymentMethodIcon(order.payment),
                      size: 12.5,
                      color: payColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      order.payment,
                      style: TextStyle(
                        color: payColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 19,
              color: KmColors.orange,
            ),
          ],
        ),
      ),
    );
  }
}

class _RestoUtilityCell extends StatelessWidget {
  const _RestoUtilityCell({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(KmRadii.control),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: KmColors.ink2),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: KmColors.ink,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                color: KmColors.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFFFBEAEA),
      borderRadius: BorderRadius.circular(KmRadii.control),
      border: Border.all(color: const Color(0xFFF3D0CE)),
    ),
    child: Row(
      children: [
        const Icon(Icons.error_outline_rounded, color: KmColors.red, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(
              color: KmColors.red,
              fontSize: 12,
              height: 1.35,
            ),
          ),
        ),
        if (onRetry != null)
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: KmColors.red,
              minimumSize: const Size(0, 36),
            ),
            child: const Text(
              'Coba lagi',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
      ],
    ),
  );
}

String _staffRoleLabel(AppState state) {
  if (!state.hasBackend) return 'Karyawan';
  return switch (state.currentMembershipRole) {
    'manager' => 'Manager',
    'cashier' => 'Kasir',
    'kitchen' => 'Kitchen',
    'waiter' => 'Waiter',
    _ => 'Karyawan',
  };
}

String? _initials(String? name) {
  final parts = name
      ?.trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .toList();
  if (parts == null || parts.isEmpty) return null;
  return parts.map((part) => part[0].toUpperCase()).join();
}

String _todayDateLabel() {
  const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final now = DateTime.now();
  return '${days[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
}

class _MiniBarChart extends StatelessWidget {
  const _MiniBarChart();

  @override
  Widget build(BuildContext context) {
    const values = [20.0, 34.0, 28.0, 48.0, 40.0, 62.0, 74.0];
    return SizedBox(
      height: 42,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: values
            .map(
              (value) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Container(
                    height: value * .48,
                    decoration: BoxDecoration(
                      color: value == 74
                          ? KmColors.orange
                          : const Color(0xFF54443A),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
