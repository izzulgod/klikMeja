import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/loading_widgets.dart';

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
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
        _topLine(context),
        const SizedBox(height: 18),
        Text(
          state.role == UserRole.owner
              ? state.hasBackend
                    ? 'Halo, ${state.currentUserName ?? 'Owner'}'
                    : 'Selamat malam, Bagas'
              : 'Halo, ${state.currentUserName ?? (state.hasBackend ? 'tim' : 'Dimas')}',
          style: kmTitleStyle(size: 24),
        ),
        const SizedBox(height: 14),
        if (state.dataError != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFBEAEA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Gagal menyegarkan data restoran: ${state.dataError}',
              style: const TextStyle(color: KmColors.red, fontSize: 10),
            ),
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
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: KmColors.soft,
          borderRadius: BorderRadius.circular(13),
        ),
        child: const Icon(Icons.restaurant, color: KmColors.orange, size: 21),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              state.currentRestaurantName ?? 'Warung Senja',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            Text(
              state.hasBackend ? _todayDateLabel() : 'Yogyakarta · Buka',
              style: const TextStyle(color: KmColors.muted, fontSize: 11.5),
            ),
          ],
        ),
      ),
      IconButton(
        onPressed: () => showKmMessage(context, 'Tidak ada notifikasi baru.'),
        icon: const Icon(
          Icons.notifications_none_rounded,
          size: 22,
          color: KmColors.ink2,
        ),
      ),
      const SizedBox(width: 4),
      InkWell(
        onTap: () => state.navigate(AppScreen.profile),
        borderRadius: BorderRadius.circular(30),
        child: CircleAvatar(
          radius: 19,
          backgroundColor: KmColors.ink,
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
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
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
          color: KmColors.orange,
          size: 20,
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Text(
            'Data restoran',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
          ),
        ),
        FilledButton(
          onPressed: state.isSeedingDemoData
              ? null
              : () => _seedDemoData(context),
          style: FilledButton.styleFrom(
            backgroundColor: KmColors.orange,
            foregroundColor: Colors.white,
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          child: Text(
            state.isSeedingDemoData ? 'Memuat...' : 'Isi data awal',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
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
    final activeCount = _activeOrdersCount();
    final visibleOrders = _dashboardOrders().take(3).toList();

    return [
      Material(
        color: const Color(0xFF1F1B18),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: () => state.navigate(AppScreen.report),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 17, 16, 17),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.trending_up_rounded,
                      color: Color(0xFFFFB184),
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'PENJUALAN HARI INI',
                      style: TextStyle(
                        color: Color(0xFFFFB184),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Laporan',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white.withValues(alpha: 0.75),
                      size: 16,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  formatRupiah(todaySales),
                  style: kmTitleStyle(size: 32).copyWith(
                    color: Colors.white,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                if (!state.hasBackend) ...[
                  const SizedBox(height: 10),
                  const _MiniBarChart(),
                ] else if (confirmedToday.isNotEmpty)
                  Text(
                    '${confirmedToday.length} transaksi · Rata-rata ${formatRupiah(avgToday)}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.62),
                      fontSize: 11.5,
                    ),
                  )
                else if (todayOrders.isNotEmpty)
                  Text(
                    '${todayOrders.length} pesanan menunggu pembayaran',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.62),
                      fontSize: 11.5,
                    ),
                  )
                else
                  Text(
                    'Belum ada transaksi hari ini',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 11.5,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      KmCard(
        onTap: () => state.navigate(AppScreen.ai),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: KmColors.soft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Center(child: KmClocheLogo(size: 26)),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'KlikMeja AI',
                    style: TextStyle(
                      color: KmColors.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  Text(
                    'Analisis penjualan & ide promo',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: KmColors.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: KmColors.muted,
              size: 20,
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      _sectionTitle(
        context,
        activeCount > 0 ? 'Pesanan aktif' : 'Pesanan terbaru',
        badge: activeCount > 0 ? '$activeCount' : null,
        onTap: () => state.navigate(AppScreen.orders),
      ),
      const SizedBox(height: 8),
      ...visibleOrders.map(
        (order) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OrderSummaryCard(
            order: order,
            onTap: () => state.selectOrder(order.id),
          ),
        ),
      ),
    ];
  }

  List<Widget> _staffDashboard(BuildContext context) {
    final activeOrders = state.orders
        .where(
          (order) =>
              order.status != OrderStatus.delivered &&
              order.status != OrderStatus.cancelled,
        )
        .toList();
    final readyCount = state.orders
        .where((o) => o.status == OrderStatus.ready)
        .length;
    final doneCount = state.orders
        .where((o) => o.status == OrderStatus.delivered)
        .length;
    final nextOrder = activeOrders.isEmpty ? null : activeOrders.first;
    final visibleOrders = _dashboardOrders().take(3).toList();

    return [
      if (nextOrder != null) ...[
        Material(
          color: const Color(0xFF1F1B18),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: () => state.selectOrder(nextOrder.id),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: KmColors.orange.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.notifications_active_outlined,
                      color: Color(0xFFFFB184),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pesanan aktif',
                          style: TextStyle(
                            color: Color(0xFFFFB184),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '#${nextOrder.displayNumber ?? nextOrder.id} · ${nextOrder.table} · ${nextOrder.payment}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white.withValues(alpha: 0.75),
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
      Row(
        children: [
          _StaffCountCard(
            label: 'Aktif',
            value: '${activeOrders.length}',
            color: KmColors.orange,
            onTap: () {
              state.setOrderTab('Aktif');
              state.navigate(AppScreen.orders);
            },
          ),
          const SizedBox(width: 8),
          _StaffCountCard(
            label: 'Siap diantar',
            value: '$readyCount',
            color: const Color(0xFF2D6A4F),
            onTap: () {
              state.setOrderTab('Aktif');
              state.setOrderFilter('Siap');
              state.navigate(AppScreen.orders);
            },
          ),
          const SizedBox(width: 8),
          _StaffCountCard(
            label: 'Selesai',
            value: '$doneCount',
            color: KmColors.ink2,
            onTap: () {
              state.setOrderTab('Selesai');
              state.navigate(AppScreen.orders);
            },
          ),
        ],
      ),
      const SizedBox(height: 20),
      _sectionTitle(
        context,
        activeOrders.isNotEmpty ? 'Pesanan terbaru' : 'Riwayat pesanan',
        badge: activeOrders.isNotEmpty ? '${activeOrders.length}' : null,
        onTap: () => state.navigate(AppScreen.orders),
      ),
      const SizedBox(height: 8),
      ...visibleOrders.map(
        (order) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OrderSummaryCard(
            order: order,
            onTap: () => state.selectOrder(order.id),
          ),
        ),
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

  int _activeOrdersCount() => state.activeOrdersCount;

  List<RestaurantOrder> _dashboardOrders() {
    final active = state.orders
        .where(
          (order) =>
              order.status != OrderStatus.delivered &&
              order.status != OrderStatus.cancelled,
        )
        .toList();
    return active.isNotEmpty ? active : state.orders;
  }

  Widget _sectionTitle(
    BuildContext context,
    String title, {
    String? badge,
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
            if (badge != null) ...[
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: KmColors.line,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: KmColors.ink2,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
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
          padding: const EdgeInsets.symmetric(horizontal: 4),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        child: const Text(
          'Lihat semua',
          style: TextStyle(
            color: KmColors.orangeDark,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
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

class _StaffCountCard extends StatelessWidget {
  const _StaffCountCard({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 11),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: KmColors.line),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Text(value, style: kmTitleStyle(size: 23).copyWith(color: color)),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: KmColors.muted, fontSize: 11),
            ),
          ],
        ),
      ),
    ),
  );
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
