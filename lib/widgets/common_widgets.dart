import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

String formatRupiahDigits(int amount) {
  final digits = amount.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) buffer.write('.');
    buffer.write(digits[index]);
  }
  return buffer.toString();
}

String formatRupiah(int amount) => 'Rp ${formatRupiahDigits(amount)}';

String formatOrderFullDateTime(DateTime? createdAt, String fallbackTime) {
  if (createdAt == null) return 'Hari ini · $fallbackTime';
  const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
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
  final local = createdAt.toLocal();
  final clock =
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  return '${days[local.weekday - 1]}, ${local.day} ${months[local.month - 1]} · $clock';
}

IconData paymentMethodIcon(String payment) {
  final lower = payment.toLowerCase();
  if (lower.contains('tunai') || lower.contains('cash')) {
    return Icons.payments_outlined;
  }
  if (lower.contains('qris')) {
    return Icons.qr_code_2_rounded;
  }
  if (lower.contains('kartu') ||
      lower.contains('debit') ||
      lower.contains('kredit') ||
      lower.contains('transfer')) {
    return Icons.credit_card_outlined;
  }
  return Icons.account_balance_wallet_outlined;
}

Color paymentMethodColor(String payment) {
  final lower = payment.toLowerCase();
  if (lower.contains('tunai') || lower.contains('cash')) {
    return const Color(0xFF2D6A4F);
  }
  if (lower.contains('qris')) {
    return const Color(0xFF2B6CB0);
  }
  if (lower.contains('kartu') ||
      lower.contains('debit') ||
      lower.contains('kredit') ||
      lower.contains('transfer')) {
    return const Color(0xFF475569);
  }
  return const Color(0xFF9A5B13);
}

Widget buildKmMenuThumbnail(
  String image, {
  double size = 48,
  double radius = 10,
}) {
  Widget fallback(BuildContext context, Object error, StackTrace? stackTrace) =>
      const Center(
        child: Icon(Icons.restaurant_outlined, color: KmColors.orange, size: 20),
      );
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: KmColors.soft,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: KmColors.line),
    ),
    child: image.isEmpty
        ? const Icon(Icons.receipt_long_outlined, color: KmColors.orange, size: 20)
        : ClipRRect(
            borderRadius: BorderRadius.circular(radius - 1),
            child: image.startsWith('http')
                ? Image.network(
                    image,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    errorBuilder: fallback,
                  )
                : Image.asset(
                    image,
                    width: size,
                    height: size,
                    fit: BoxFit.cover,
                    errorBuilder: fallback,
                  ),
          ),
  );
}

String formatOrderTimeLabel(
  DateTime? createdAt,
  String fallbackTime, {
  bool includeToday = false,
}) {
  if (createdAt == null) {
    return includeToday ? 'Hari ini · $fallbackTime' : fallbackTime;
  }
  final local = createdAt.toLocal();
  final clock =
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  final now = DateTime.now();
  final days = DateTime(now.year, now.month, now.day)
      .difference(DateTime(local.year, local.month, local.day))
      .inDays;
  if (days <= 0) return includeToday ? 'Hari ini · $clock' : clock;
  if (days == 1) return 'Kemarin · $clock';
  return '${local.day}/${local.month} · $clock';
}

void showKmMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: KmColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
}

Future<String?> showKmTextInputDialog(
  BuildContext context, {
  required String title,
  String? description,
  String initialValue = '',
  String? labelText,
  String? hintText,
  String confirmLabel = 'Simpan',
  IconData? prefixIcon,
  int? maxLength,
  TextInputType? keyboardType,
}) => showDialog<String>(
  context: context,
  builder: (_) => _KmTextInputDialog(
    title: title,
    description: description,
    initialValue: initialValue,
    labelText: labelText,
    hintText: hintText,
    confirmLabel: confirmLabel,
    prefixIcon: prefixIcon,
    maxLength: maxLength,
    keyboardType: keyboardType,
  ),
);

class _KmTextInputDialog extends StatefulWidget {
  const _KmTextInputDialog({
    required this.title,
    required this.initialValue,
    required this.confirmLabel,
    this.description,
    this.labelText,
    this.hintText,
    this.prefixIcon,
    this.maxLength,
    this.keyboardType,
  });

  final String title;
  final String? description;
  final String initialValue;
  final String? labelText;
  final String? hintText;
  final String confirmLabel;
  final IconData? prefixIcon;
  final int? maxLength;
  final TextInputType? keyboardType;

  @override
  State<_KmTextInputDialog> createState() => _KmTextInputDialogState();
}

class _KmTextInputDialogState extends State<_KmTextInputDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(KmRadii.card),
    ),
    title: Text(widget.title, style: kmTitleStyle(size: 18)),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.description != null) ...[
          Text(
            widget.description!,
            style: const TextStyle(
              color: KmColors.ink2,
              fontSize: 12,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
        ],
        TextField(
          controller: _controller,
          autofocus: true,
          maxLength: widget.maxLength,
          keyboardType: widget.keyboardType,
          textInputAction: TextInputAction.done,
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
          decoration: InputDecoration(
            labelText: widget.labelText,
            hintText: widget.hintText,
            prefixIcon: widget.prefixIcon == null
                ? null
                : Icon(widget.prefixIcon, size: 19),
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text.trim()),
        style: FilledButton.styleFrom(
          backgroundColor: KmColors.orange,
          foregroundColor: Colors.white,
        ),
        child: Text(widget.confirmLabel),
      ),
    ],
  );
}

class KmCard extends StatelessWidget {
  const KmCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.onTap,
    this.color = Colors.white,
    this.borderRadius = KmRadii.card,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final double borderRadius;

  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(borderRadius),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          border: Border.all(color: KmColors.line),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: child,
      ),
    ),
  );
}

class KmPrimaryButton extends StatelessWidget {
  const KmPrimaryButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 50,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: FilledButton.icon(
      onPressed: onPressed,
      icon: icon == null ? const SizedBox.shrink() : Icon(icon, size: 18),
      label: Text(label, style: kmButtonStyle()),
      style: FilledButton.styleFrom(
        backgroundColor: KmColors.orange,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KmRadii.control),
        ),
      ),
    ),
  );
}

class KmTag extends StatelessWidget {
  const KmTag({
    required this.label,
    this.background = KmColors.soft,
    this.foreground = KmColors.orangeDark,
    super.key,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(KmRadii.tag),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: foreground,
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class KmPill extends StatelessWidget {
  const KmPill({
    required this.label,
    this.background = KmColors.soft,
    this.foreground = KmColors.orangeDark,
    this.dot,
    super.key,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Color? dot;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(KmRadii.tag),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dot != null) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

Color statusColor(OrderStatus status) => switch (status) {
  OrderStatus.awaitingPayment => KmColors.amber,
  OrderStatus.waitingQueue => KmColors.ink2,
  OrderStatus.processing => KmColors.orangeDark,
  OrderStatus.ready => KmColors.green,
  OrderStatus.delivered => KmColors.muted,
  OrderStatus.cancelled => KmColors.red,
};

IconData statusIcon(OrderStatus status) => switch (status) {
  OrderStatus.awaitingPayment => Icons.schedule_rounded,
  OrderStatus.waitingQueue => Icons.hourglass_top_rounded,
  OrderStatus.processing => Icons.local_fire_department_outlined,
  OrderStatus.ready => Icons.check_circle_outline_rounded,
  OrderStatus.delivered => Icons.done_all_rounded,
  OrderStatus.cancelled => Icons.cancel_outlined,
};

Color statusBackground(OrderStatus status) => switch (status) {
  OrderStatus.awaitingPayment => const Color(0xFFFCF6EC),
  OrderStatus.waitingQueue => const Color(0xFFF5F3F0),
  OrderStatus.processing => const Color(0xFFFFF3EC),
  OrderStatus.ready => const Color(0xFFEDF6F1),
  OrderStatus.delivered => KmColors.wash,
  OrderStatus.cancelled => const Color(0xFFFDF2F2),
};

class OrderStatusPill extends StatelessWidget {
  const OrderStatusPill({required this.status, super.key});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(statusIcon(status), size: 13.5, color: color),
        const SizedBox(width: 4.5),
        Flexible(
          child: Text(
            status.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class OrderSummaryCard extends StatelessWidget {
  const OrderSummaryCard({required this.order, required this.onTap, super.key});

  final RestaurantOrder order;
  final VoidCallback onTap;

  IconData _itemIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('teh') ||
        lower.contains('kopi') ||
        lower.contains('jus') ||
        lower.contains('es ') ||
        lower.contains('susu') ||
        lower.contains('air ') ||
        lower.contains('minum') ||
        lower.contains('matcha') ||
        lower.contains('coklat') ||
        lower.contains('lemon') ||
        lower.contains('jeruk')) {
      return Icons.local_cafe_outlined;
    }
    if (lower.contains('pisang') ||
        lower.contains('roti') ||
        lower.contains('kentang') ||
        lower.contains('kue') ||
        lower.contains('camil') ||
        lower.contains('gorengan') ||
        lower.contains('brownies')) {
      return Icons.bakery_dining_outlined;
    }
    return Icons.restaurant_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final visibleLines = order.lines.take(3).toList();
    final remainingCount = order.lines.length - visibleLines.length;
    return KmCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              order.table,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: KmColors.ink2,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        formatOrderTimeLabel(order.createdAt, order.time),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: KmColors.muted,
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: OrderStatusPill(status: order.status),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: KmColors.line),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                buildKmMenuThumbnail(
                  order.lines.isEmpty ? '' : order.lines.first.image,
                  size: 46,
                  radius: 10,
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: order.lines.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.symmetric(vertical: 13),
                          child: Text(
                            'Rincian tidak tersedia',
                            style: TextStyle(
                              color: KmColors.muted,
                              fontSize: 11.5,
                            ),
                          ),
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < visibleLines.length; i++) ...[
                              if (i > 0) const SizedBox(height: 5),
                              Row(
                                children: [
                                  Icon(
                                    _itemIcon(visibleLines[i].name),
                                    size: 13.5,
                                    color: KmColors.muted,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      visibleLines[i].name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: KmColors.ink2,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '×${visibleLines[i].quantity}',
                                    style: const TextStyle(
                                      color: KmColors.ink,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (remainingCount > 0) ...[
                              const SizedBox(height: 4),
                              Text(
                                '+$remainingCount item lainnya',
                                style: const TextStyle(
                                  color: KmColors.muted,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 10, 11),
            child: Row(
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
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: KmColors.ink,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 1,
                  height: 13,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  color: KmColors.line,
                ),
                Icon(
                  paymentMethodIcon(order.payment),
                  size: 13.5,
                  color: paymentMethodColor(order.payment),
                ),
                const SizedBox(width: 4.5),
                Text(
                  order.payment,
                  style: TextStyle(
                    color: paymentMethodColor(order.payment),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: KmColors.orange,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PageHeading extends StatelessWidget {
  const PageHeading({
    required this.title,
    this.subtitle,
    this.trailing,
    this.onBack,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (onBack != null)
        IconButton(
          onPressed: onBack,
          icon: const Icon(Icons.arrow_back_rounded),
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
        ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: kmTitleStyle(size: 24)),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: const TextStyle(fontSize: 12, color: KmColors.muted),
              ),
            ],
          ],
        ),
      ),
      ?trailing,
    ],
  );
}

class BottomNav extends StatelessWidget {
  const BottomNav({required this.state, required this.active, super.key});

  final AppState state;
  final AppScreen active;

  @override
  Widget build(BuildContext context) {
    final activeOrders = state.activeOrdersCount;
    final items = state.role == UserRole.owner
        ? <(String, IconData, IconData, AppScreen)>[
            ('Beranda', Icons.home_outlined, Icons.home_rounded, AppScreen.home),
            (
              'Pesanan',
              Icons.receipt_long_outlined,
              Icons.receipt_long_rounded,
              AppScreen.orders,
            ),
            (
              'AI',
              Icons.auto_awesome_outlined,
              Icons.auto_awesome_rounded,
              AppScreen.ai,
            ),
            (
              'Laporan',
              Icons.bar_chart_outlined,
              Icons.bar_chart_rounded,
              AppScreen.report,
            ),
            (
              'Menu',
              Icons.restaurant_menu_outlined,
              Icons.restaurant_menu_rounded,
              AppScreen.menu,
            ),
          ]
        : <(String, IconData, IconData, AppScreen)>[
            ('Beranda', Icons.home_outlined, Icons.home_rounded, AppScreen.home),
            (
              'Pesanan',
              Icons.receipt_long_outlined,
              Icons.receipt_long_rounded,
              AppScreen.orders,
            ),
            (
              'Menu',
              Icons.restaurant_menu_outlined,
              Icons.restaurant_menu_rounded,
              AppScreen.menu,
            ),
            (
              'Profil',
              Icons.person_outline_rounded,
              Icons.person_rounded,
              AppScreen.profile,
            ),
          ];
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: KmColors.line)),
      ),
      padding: const EdgeInsets.fromLTRB(6, 4, 6, 8),
      child: Row(
        children: items.map((item) {
          final screen = item.$4;
          final selected =
              active == screen ||
              (active == AppScreen.orderDetail &&
                  screen == AppScreen.orders) ||
              (active == AppScreen.menuForm && screen == AppScreen.menu) ||
              (active == AppScreen.employeeForm &&
                  screen == AppScreen.profile) ||
              ((active == AppScreen.aiSales ||
                      active == AppScreen.aiReviews ||
                      active == AppScreen.aiSummary) &&
                  screen == AppScreen.ai);
          final color = selected ? KmColors.orangeDark : KmColors.muted;
          final showOrderBadge =
              screen == AppScreen.orders && activeOrders > 0;
          return Expanded(
            child: Semantics(
              button: true,
              selected: selected,
              label: item.$1,
              child: InkWell(
                onTap: () => state.navigate(screen),
                borderRadius: BorderRadius.circular(KmRadii.control),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: selected ? 22 : 0,
                        height: 3,
                        margin: const EdgeInsets.only(bottom: 5),
                        decoration: BoxDecoration(
                          color: KmColors.orange,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            selected ? item.$3 : item.$2,
                            color: selected ? KmColors.orange : KmColors.muted,
                            size: 22,
                          ),
                          if (showOrderBadge)
                            Positioned(
                              right: -8,
                              top: -4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4.5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? KmColors.orange
                                      : KmColors.espresso,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  activeOrders > 99 ? '99+' : '$activeOrders',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    required this.state,
    required this.child,
    this.showNav = true,
    this.active,
    super.key,
  });

  final AppState state;
  final Widget child;
  final bool showNav;
  final AppScreen? active;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(bottom: false, child: child),
    bottomNavigationBar: showNav
        ? SafeArea(
            top: false,
            child: BottomNav(state: state, active: active ?? state.screen),
          )
        : null,
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    required this.description,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String description;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 38, color: KmColors.muted),
        const SizedBox(height: 12),
        Text(title, style: kmTitleStyle(size: 17), textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(
          description,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: KmColors.muted,
            fontSize: 12.5,
            height: 1.45,
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: onAction,
            style: OutlinedButton.styleFrom(
              foregroundColor: KmColors.ink,
              side: const BorderSide(color: KmColors.line),
              minimumSize: const Size(0, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(KmRadii.control),
              ),
            ),
            child: Text(
              actionLabel!,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    ),
  );
}
