import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({required this.state, super.key});

  final AppState state;

  static const _activeFilters = [
    'Semua',
    'Bayar',
    'Antrean',
    'Diproses',
    'Siap',
  ];

  static const _completedFilters = [
    'Semua',
    'Selesai',
    'Dibatalkan',
  ];

  @override
  Widget build(BuildContext context) {
    final isCompletedTab = state.orderTab == 'Selesai';
    final filters = isCompletedTab ? _completedFilters : _activeFilters;
    final activeCount = state.activeOrdersCount;
    final completedCount = state.completedOrdersCount;

    return AppScaffold(
      state: state,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeading(
                  title: 'Pesanan',
                  trailing: IconButton(
                    tooltip: 'Perbarui pesanan',
                    onPressed: () async {
                      try {
                        await state.refreshData();
                        if (context.mounted) {
                          showKmMessage(context, 'Daftar pesanan diperbarui.');
                        }
                      } catch (error) {
                        if (context.mounted) {
                          showKmMessage(context, error.toString());
                        }
                      }
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white,
                      side: const BorderSide(color: KmColors.line),
                    ),
                  ),
                ),
                if (state.dataError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Gagal menyegarkan data: ${state.dataError}',
                    style: const TextStyle(color: KmColors.red, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: KmColors.line,
                    borderRadius: BorderRadius.circular(KmRadii.control),
                  ),
                  child: Row(
                    children: [
                      _OrderTabButton(
                        label: 'Aktif',
                        count: activeCount,
                        selected: !isCompletedTab,
                        onTap: () => state.setOrderTab('Aktif'),
                      ),
                      const SizedBox(width: 4),
                      _OrderTabButton(
                        label: 'Selesai',
                        count: completedCount,
                        selected: isCompletedTab,
                        onTap: () => state.setOrderTab('Selesai'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: filters.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 7),
                    itemBuilder: (context, index) {
                      final filter = filters[index];
                      final selected = state.orderFilter == filter;
                      return ChoiceChip(
                        label: Text(filter),
                        selected: selected,
                        onSelected: (_) => state.setOrderFilter(filter),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : KmColors.ink2,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                        selectedColor: KmColors.espresso,
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: selected ? KmColors.espresso : KmColors.line,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
                        visualDensity: VisualDensity.compact,
                        showCheckmark: false,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(KmRadii.chip),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: state.filteredOrders.isEmpty
                ? EmptyState(
                    title: state.orderFilter != 'Semua'
                        ? 'Tidak ada pesanan "${state.orderFilter}"'
                        : isCompletedTab
                        ? 'Belum ada pesanan selesai'
                        : 'Tidak ada pesanan aktif',
                    description: state.orderFilter != 'Semua'
                        ? 'Coba pilih filter lain atau lihat semua pesanan.'
                        : isCompletedTab
                        ? 'Pesanan yang sudah diantar atau dibatalkan akan tampil di sini.'
                        : 'Semua pesanan saat ini sudah beres. Pesanan baru akan muncul otomatis.',
                    icon: isCompletedTab
                        ? Icons.task_alt_rounded
                        : Icons.receipt_long_outlined,
                    actionLabel: state.orderFilter != 'Semua'
                        ? 'Tampilkan semua'
                        : null,
                    onAction: state.orderFilter != 'Semua'
                        ? () => state.setOrderFilter('Semua')
                        : null,
                  )
                : RefreshIndicator(
                    color: KmColors.orange,
                    onRefresh: () async {
                      try {
                        await state.refreshData();
                      } catch (error) {
                        if (context.mounted) {
                          showKmMessage(context, error.toString());
                        }
                      }
                    },
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                      itemCount: state.filteredOrders.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final order = state.filteredOrders[index];
                        return OrderSummaryCard(
                          order: order,
                          onTap: () => state.selectOrder(order.id),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _OrderTabButton extends StatelessWidget {
  const _OrderTabButton({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: KmColors.ink.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? KmColors.ink : KmColors.muted,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? KmColors.orangeDark : KmColors.muted,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({required this.state, super.key});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final order = state.selectedOrder;
    final nextStatus = switch (order.status) {
      OrderStatus.awaitingPayment => OrderStatus.waitingQueue,
      OrderStatus.waitingQueue => OrderStatus.processing,
      OrderStatus.processing => OrderStatus.ready,
      OrderStatus.ready => OrderStatus.delivered,
      OrderStatus.delivered => null,
      OrderStatus.cancelled => null,
    };
    final actionLabel = switch (order.status) {
      OrderStatus.awaitingPayment =>
        order.payment == 'Tunai'
            ? 'Konfirmasi Pembayaran Tunai'
            : 'Konfirmasi Pembayaran ${order.payment}',
      OrderStatus.waitingQueue => 'Mulai Proses',
      OrderStatus.processing => 'Tandai Siap Diantar',
      OrderStatus.ready => 'Tandai Sudah Diantar',
      OrderStatus.delivered => '',
      OrderStatus.cancelled => '',
    };
    final isUnpaid = order.status == OrderStatus.awaitingPayment;
    final isCancelled = order.status == OrderStatus.cancelled;
    final itemCount = order.lines.fold<int>(
      0,
      (total, line) => total + line.quantity,
    );

    return AppScaffold(
      state: state,
      showNav: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 16, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: () => state.navigate(AppScreen.orders),
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '#${order.displayNumber ?? order.id} · ${order.table.toUpperCase()}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: KmColors.muted,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              '·',
                              style: TextStyle(
                                color: Color(0xFFC7BFB5),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Flexible(
                            child: Text(
                              order.status.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: statusColor(order.status),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text('Detail Pesanan', style: kmTitleStyle(size: 23)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
              children: [
                KmCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.schedule_rounded,
                              size: 19,
                              color: KmColors.ink2,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Waktu pesan',
                                    style: TextStyle(
                                      color: KmColors.muted,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    formatOrderFullDateTime(
                                      order.createdAt,
                                      order.time,
                                    ),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: KmColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  isCancelled
                                      ? 'Dibatalkan'
                                      : isUnpaid
                                      ? 'Belum bayar'
                                      : 'Lunas',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: isCancelled
                                        ? KmColors.red
                                        : isUnpaid
                                        ? statusColor(
                                            OrderStatus.awaitingPayment,
                                          )
                                        : KmColors.green,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      paymentMethodIcon(order.payment),
                                      size: 13,
                                      color: paymentMethodColor(order.payment),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      order.payment,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: paymentMethodColor(
                                          order.payment,
                                        ),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: KmColors.line),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 11, 14, 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.person_outline_rounded,
                              size: 19,
                              color: KmColors.ink2,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Pelanggan',
                                    style: TextStyle(
                                      color: KmColors.muted,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    order.customer,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: KmColors.ink,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _OrderTimelineCard(order: order),
                const SizedBox(height: 12),
                KmCard(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Rincian pesanan',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: KmColors.ink,
                              ),
                            ),
                          ),
                          Text(
                            '$itemCount item',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: KmColors.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (var i = 0; i < order.lines.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        Row(
                          children: [
                            buildKmMenuThumbnail(
                              order.lines[i].image,
                              size: 44,
                              radius: 10,
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    order.lines[i].name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: KmColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${order.lines[i].quantity} × ${formatRupiah(order.lines[i].price)}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: KmColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatRupiah(
                                order.lines[i].price * order.lines[i].quantity,
                              ),
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: KmColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(height: 1, color: KmColors.line),
                      ),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Total bayar',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: KmColors.ink,
                              ),
                            ),
                          ),
                          Text(
                            formatRupiah(order.total),
                            style: kmTitleStyle(size: 19),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _PaymentStatusCard(order: order),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: KmColors.line)),
            ),
            child: SafeArea(
              top: false,
              child: nextStatus != null
                  ? KmPrimaryButton(
                      label: actionLabel,
                      onPressed: () async {
                        try {
                          await state.updateOrderStatus(nextStatus);
                          if (context.mounted) {
                            showKmMessage(
                              context,
                              'Status pesanan diperbarui: ${nextStatus.label}.',
                            );
                          }
                        } catch (error) {
                          if (context.mounted) {
                            showKmMessage(context, error.toString());
                          }
                        }
                      },
                    )
                  : OutlinedButton.icon(
                      onPressed: () => state.navigate(AppScreen.orders),
                      icon: const Icon(Icons.list_alt_rounded, size: 18),
                      label: const Text('Kembali ke Daftar Pesanan'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderTimelineCard extends StatelessWidget {
  const _OrderTimelineCard({required this.order});

  final RestaurantOrder order;

  @override
  Widget build(BuildContext context) {
    final isCancelled = order.status == OrderStatus.cancelled;
    const steps = [
      (OrderStatus.awaitingPayment, 'Pembayaran'),
      (OrderStatus.waitingQueue, 'Antrean'),
      (OrderStatus.processing, 'Diproses'),
      (OrderStatus.ready, 'Siap Diantar'),
      (OrderStatus.delivered, 'Sudah Diantar'),
    ];
    final currentIndex = steps.indexWhere((step) => step.$1 == order.status);
    final summaryText = switch (order.status) {
      OrderStatus.awaitingPayment => 'Perlu konfirmasi',
      OrderStatus.delivered => 'Selesai',
      OrderStatus.cancelled => 'Dibatalkan',
      _ => 'Sedang berjalan',
    };

    return KmCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Status pesanan',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: KmColors.ink,
                  ),
                ),
              ),
              Text(
                summaryText,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: statusColor(order.status),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (isCancelled)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.cancel_outlined,
                    size: 20,
                    color: KmColors.red,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Pesanan ini telah dibatalkan.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: KmColors.red,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < steps.length; i++)
              _TimelineStepRow(
                title: steps[i].$2,
                subtitle: _stepSubtitle(i, currentIndex, order),
                isDone: i < currentIndex ||
                    (order.status == OrderStatus.delivered &&
                        i == steps.length - 1),
                isCurrent: i == currentIndex &&
                    order.status != OrderStatus.delivered,
                isLast: i == steps.length - 1,
              ),
        ],
      ),
    );
  }

  String _stepSubtitle(int index, int currentIndex, RestaurantOrder order) {
    if (order.status == OrderStatus.delivered) {
      return switch (index) {
        0 => 'Lunas · ${order.payment}',
        4 => 'Pesanan telah diantar',
        _ => 'Selesai',
      };
    }
    if (index < currentIndex) {
      return index == 0 ? 'Lunas · ${order.payment}' : 'Selesai';
    }
    if (index == currentIndex) {
      return switch (index) {
        0 => '${order.time} · ${order.payment}',
        1 => 'Masuk antrean dapur',
        2 => 'Sedang disiapkan',
        3 => 'Siap diantar ke ${order.table}',
        _ => 'Selesai',
      };
    }
    if (index == currentIndex + 1) {
      return switch (index) {
        1 => 'Menunggu konfirmasi',
        2 => 'Menunggu giliran masak',
        3 => 'Menunggu selesai masak',
        4 => 'Menunggu pengantaran',
        _ => 'Belum dimulai',
      };
    }
    return 'Belum dimulai';
  }
}

class _TimelineStepRow extends StatelessWidget {
  const _TimelineStepRow({
    required this.title,
    required this.subtitle,
    required this.isDone,
    required this.isCurrent,
    required this.isLast,
  });

  final String title;
  final String subtitle;
  final bool isDone;
  final bool isCurrent;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final active = isDone || isCurrent;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 22,
            child: Column(
              children: [
                if (isDone)
                  Container(
                    width: 18,
                    height: 18,
                    decoration: const BoxDecoration(
                      color: KmColors.ink,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 12,
                    ),
                  )
                else if (isCurrent)
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: KmColors.orange,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: KmColors.soft,
                        width: 3,
                      ),
                    ),
                    child: Center(
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFFD6CEC4),
                        width: 1.5,
                      ),
                    ),
                  ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.8,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: isDone ? KmColors.ink : const Color(0xFFE7E0D8),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 4 : 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? KmColors.ink : KmColors.muted,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: isCurrent ? KmColors.orangeDark : KmColors.muted,
                      fontWeight: isCurrent ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentStatusCard extends StatelessWidget {
  const _PaymentStatusCard({required this.order});

  final RestaurantOrder order;

  @override
  Widget build(BuildContext context) {
    final isUnpaid = order.status == OrderStatus.awaitingPayment;
    final isCancelled = order.status == OrderStatus.cancelled;

    if (isCancelled) {
      return KmCard(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.cancel_outlined, color: KmColors.red, size: 22),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                'Pembayaran dibatalkan · ${formatRupiah(order.total)}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: KmColors.ink2,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (isUnpaid) {
      return KmCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  paymentMethodIcon(order.payment),
                  color: KmColors.ink2,
                  size: 20,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pembayaran ${order.payment.toLowerCase()}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: KmColors.muted,
                        ),
                      ),
                      Text(
                        formatRupiah(order.total),
                        style: kmTitleStyle(size: 18),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Belum dibayar',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: statusColor(OrderStatus.awaitingPayment),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              order.payment == 'Tunai'
                  ? 'Pastikan uang tunai sudah diterima sebelum konfirmasi.'
                  : 'Pastikan transaksi ${order.payment} sudah masuk sebelum konfirmasi.',
              style: const TextStyle(
                fontSize: 11,
                color: KmColors.muted,
              ),
            ),
          ],
        ),
      );
    }

    return KmCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            color: KmColors.green,
            size: 22,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pembayaran lunas',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: KmColors.ink,
                  ),
                ),
                Text(
                  '${order.payment} · ${formatRupiah(order.total)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: KmColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const Text(
            'Lunas',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: KmColors.green,
            ),
          ),
        ],
      ),
    );
  }
}
