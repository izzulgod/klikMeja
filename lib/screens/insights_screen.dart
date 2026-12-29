import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/loading_widgets.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({required this.state, super.key});

  final AppState state;

  @override
  Widget build(BuildContext context) => AppScaffold(
    state: state,
    child: RefreshIndicator(
      color: KmColors.orange,
      onRefresh: () async {
        if (state.hasBackend) await state.loadReport();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
        PageHeading(
          title: 'Laporan',
          subtitle: state.currentRestaurantName ?? 'Pantau performa restoran',
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFEDE8E1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: const [
              ('Hari ini', 'Hari'),
              ('Minggu ini', 'Minggu'),
              ('Bulan ini', 'Bulan'),
              ('Tahun ini', 'Tahun'),
            ].map((item) {
              final selected = state.reportPeriod == item.$1;
              return Expanded(
                child: InkWell(
                  onTap: () => state.setReportPeriod(item.$1),
                  borderRadius: BorderRadius.circular(10),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: KmColors.ink.withValues(alpha: 0.06),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      item.$2,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? KmColors.ink : KmColors.muted,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 15),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child:
              state.hasBackend &&
                  (!state.reportLoaded || state.reportLoading) &&
                  state.reportError == null
              ? const KeyedSubtree(
                  key: ValueKey('report_loading'),
                  child: KmReportSkeleton(),
                )
              : KeyedSubtree(
                  key: ValueKey(
                    'report_loaded_${state.reportPeriod}_${state.reportSales}_${state.reportOrderCount}',
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1F1B18),
                          borderRadius: BorderRadius.circular(18),
                        ),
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
                                Text(
                                  'TOTAL PENJUALAN · ${state.reportPeriod.toUpperCase()}',
                                  style: const TextStyle(
                                    color: Color(0xFFFFB184),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 7),
                            Text(
                              formatRupiah(
                                state.hasBackend
                                    ? state.reportSales
                                    : state.reportPeriod == 'Hari ini'
                                    ? 2480000
                                    : state.reportPeriod == 'Minggu ini'
                                    ? 4280000
                                    : state.reportPeriod == 'Tahun ini'
                                    ? 28940000
                                    : 18420000,
                              ),
                              style: kmTitleStyle(size: 31)
                                  .copyWith(color: Colors.white),
                            ),
                            if (state.reportError != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                state.reportError!,
                                style: const TextStyle(
                                  color: KmColors.red,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                            if (state.hasBackend) ...[
                              const SizedBox(height: 4),
                              Text(
                                state.reportOrderCount == 0
                                    ? 'Belum ada pesanan terkonfirmasi'
                                    : '${state.reportOrderCount} pesanan · Rata-rata ${formatRupiah((state.reportSales / state.reportOrderCount).round())}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.65),
                                  fontSize: 11.5,
                                ),
                              ),
                            ] else ...[
                              const SizedBox(height: 5),
                              const Text(
                                'Naik 12,8% dari periode sebelumnya · demo',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 15),
                              const _SalesBars(),
                            ],
                          ],
                        ),
                      ),
                      if (!state.hasBackend) ...[
                        const SizedBox(height: 11),
                        Row(
                          children: [
                            Expanded(
                              child: _ReportMetric(
                                icon: Icons.receipt_long_outlined,
                                value: '${state.orders.length}',
                                label: 'Total pesanan',
                                color: KmColors.orange,
                                onTap: () => state.navigate(AppScreen.orders),
                              ),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: _ReportMetric(
                                icon: Icons.star_outline_rounded,
                                value: '4,8',
                                label: 'Rating rata-rata · demo',
                                color: KmColors.amber,
                                onTap: () => state.navigate(AppScreen.reviews),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 13),
                      KmCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Menu terlaris',
                                    style: kmTitleStyle(size: 17),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      state.navigate(AppScreen.menu),
                                  child: const Text(
                                    'Lihat menu',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            if (state.hasBackend && state.reportTopItems.isEmpty)
                              const Text(
                                'Belum ada item terjual pada periode ini.',
                                style: TextStyle(
                                  color: KmColors.muted,
                                  fontSize: 10,
                                ),
                              )
                            else if (state.hasBackend)
                              ...state.reportTopItems.asMap().entries.map((
                                entry,
                              ) {
                                final maximum =
                                    (state.reportTopItems.first['quantity']
                                            as num)
                                        .toDouble();
                                final quantity =
                                    (entry.value['quantity'] as num).toDouble();
                                return _TopMenuRow(
                                  rank: (entry.key + 1)
                                      .toString()
                                      .padLeft(2, '0'),
                                  name: entry.value['name'] as String,
                                  count: '${quantity.toInt()} terjual',
                                  percent:
                                      maximum == 0 ? 0 : quantity / maximum,
                                );
                              })
                            else ...[
                              const _TopMenuRow(
                                rank: '01',
                                name: 'Nasi Goreng Kampung',
                                count: '128 terjual · demo',
                                percent: .9,
                              ),
                              const _TopMenuRow(
                                rank: '02',
                                name: 'Ayam Bakar Madu',
                                count: '96 terjual · demo',
                                percent: .68,
                              ),
                              const _TopMenuRow(
                                rank: '03',
                                name: 'Es Teh Manis',
                                count: '84 terjual · demo',
                                percent: .52,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        if (!state.hasBackend) ...[
          const SizedBox(height: 11),
          KmCard(
            onTap: () => state.navigate(AppScreen.reviews),
            child: const Row(
              children: [
                Icon(
                  Icons.rate_review_outlined,
                  color: KmColors.orange,
                  size: 20,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ulasan pelanggan',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Lihat masukan terbaru · demo',
                        style: TextStyle(color: KmColors.muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: KmColors.muted),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        KmCard(
          onTap: () => state.askAi(
            'Analisis penjualan 30 hari terakhir',
            newSession: true,
          ),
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
                      'Tanya KlikMeja AI',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Analisis performa penjualan 30 hari terakhir',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: KmColors.muted, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: KmColors.muted),
            ],
          ),
        ),
      ],
    ),
    ),
  );
}

class _SalesBars extends StatelessWidget {
  const _SalesBars();

  @override
  Widget build(BuildContext context) {
    const values = [33.0, 49.0, 37.0, 66.0, 52.0, 78.0, 60.0];
    const labels = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
    return SizedBox(
      height: 85,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(
          values.length,
          (index) => Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(
                  height: values[index],
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: index == 5
                        ? KmColors.orange
                        : const Color(0xFF59483D),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  labels[index],
                  style: const TextStyle(color: Colors.white60, fontSize: 8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReportMetric extends StatelessWidget {
  const _ReportMetric({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => KmCard(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: kmTitleStyle(size: 19),
        ),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: KmColors.muted, fontSize: 11),
        ),
      ],
    ),
  );
}

class _TopMenuRow extends StatelessWidget {
  const _TopMenuRow({
    required this.rank,
    required this.name,
    required this.count,
    required this.percent,
  });

  final String rank;
  final String name;
  final String count;
  final double percent;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(
      children: [
        Text(
          rank,
          style: const TextStyle(
            color: KmColors.muted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    count,
                    style: const TextStyle(
                      color: KmColors.muted,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: LinearProgressIndicator(
                  value: percent,
                  minHeight: 5,
                  backgroundColor: KmColors.wash,
                  color: KmColors.orange,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({required this.state, super.key});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    if (state.hasBackend) {
      return AppScaffold(
        state: state,
        showNav: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 13),
              child: PageHeading(
                title: 'Ulasan Pelanggan',
                subtitle: 'Belum terhubung ke backend',
                onBack: () => state.navigate(AppScreen.report),
              ),
            ),
            const Expanded(
              child: EmptyState(
                title: 'Ulasan belum tersedia',
                description:
                    'Data ulasan pelanggan belum terhubung ke backend.',
                icon: Icons.rate_review_outlined,
              ),
            ),
          ],
        ),
      );
    }
    final reviews = _reviews
        .where(
          (review) =>
              state.reviewFilter == 'Semua' ||
              (state.reviewFilter == '5 bintang' && review.$2 == 5) ||
              (state.reviewFilter == '4 bintang' && review.$2 == 4),
        )
        .toList();
    return AppScaffold(
      state: state,
      showNav: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 13),
            child: PageHeading(
              title: 'Ulasan Pelanggan',
              subtitle: 'Masukan untuk Warung Senja',
              onBack: () => state.navigate(AppScreen.report),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: KmCard(
              color: KmColors.ink,
              child: Row(
                children: [
                  const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFFFB84D),
                    size: 34,
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '4,8',
                        style: kmTitleStyle(size: 28)
                            .copyWith(color: Colors.white),
                      ),
                      const Text(
                        'dari 128 ulasan',
                        style: TextStyle(color: Colors.white70, fontSize: 9),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      _StarDistribution(stars: 5, count: '84'),
                      _StarDistribution(stars: 4, count: '32'),
                      _StarDistribution(stars: 3, count: '8'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 47,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              scrollDirection: Axis.horizontal,
              children: ['Semua', '5 bintang', '4 bintang']
                  .map(
                    (filter) => Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: ChoiceChip(
                        label: Text(filter),
                        selected: state.reviewFilter == filter,
                        onSelected: (_) => state.setReviewFilter(filter),
                        selectedColor: KmColors.ink,
                        backgroundColor: Colors.white,
                        labelStyle: TextStyle(
                          color: state.reviewFilter == filter
                              ? Colors.white
                              : KmColors.ink2,
                          fontSize: 9,
                        ),
                        side: const BorderSide(color: KmColors.line),
                        showCheckmark: false,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
              itemCount: reviews.length,
              separatorBuilder: (_, _) => const SizedBox(height: 9),
              itemBuilder: (context, index) {
                final review = reviews[index];
                return KmCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 17,
                            backgroundColor: KmColors.soft,
                            child: Text(
                              review.$1[0],
                              style: const TextStyle(
                                color: KmColors.orangeDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  review.$1,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  review.$3,
                                  style: const TextStyle(
                                    color: KmColors.muted,
                                    fontSize: 8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _Stars(count: review.$2),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        review.$4,
                        style: const TextStyle(
                          color: KmColors.ink2,
                          fontSize: 10,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Pesanan: ${review.$5}',
                        style: const TextStyle(
                          color: KmColors.muted,
                          fontSize: 8,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  static const _reviews = [
    (
      'Nadia Putri',
      5,
      'Hari ini · 19.58',
      'Nasi gorengnya enak banget, porsinya pas dan datang cepat!',
      'Nasi Goreng Kampung',
    ),
    (
      'Rizky Pratama',
      5,
      'Hari ini · 19.41',
      'Ayam bakarnya juicy, bumbunya meresap. Bakal pesan lagi.',
      'Ayam Bakar Madu',
    ),
    (
      'Dewi Anggraini',
      4,
      'Kemarin · 20.15',
      'Rasa sotonya mantap, tempatnya juga nyaman.',
      'Soto Ayam Lamongan',
    ),
    (
      'Andi Wijaya',
      4,
      'Kemarin · 18.40',
      'Pelayanan ramah, es tehnya segar.',
      'Es Teh Manis',
    ),
  ];
}

class _StarDistribution extends StatelessWidget {
  const _StarDistribution({required this.stars, required this.count});

  final int stars;
  final String count;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Text('$stars', style: const TextStyle(color: Colors.white, fontSize: 9)),
      const Icon(Icons.star_rounded, color: Color(0xFFFFB84D), size: 12),
      const SizedBox(width: 4),
      Text(count, style: const TextStyle(color: Colors.white70, fontSize: 8)),
    ],
  );
}

class _Stars extends StatelessWidget {
  const _Stars({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: List.generate(
      5,
      (index) => Icon(
        Icons.star_rounded,
        color: index < count ? const Color(0xFFF4A625) : KmColors.line,
        size: 13,
      ),
    ),
  );
}

class AiScreen extends StatefulWidget {
  const AiScreen({required this.state, super.key});

  final AppState state;

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  final _prompt = TextEditingController();
  final _promptFocus = FocusNode();

  static const _suggestions = <(IconData, String, String, String)>[
    (
      Icons.trending_up_rounded,
      'Analisis penjualan 30 hari terakhir',
      'Lihat omzet dan menu terlaris',
      'Analisis penjualan 30 hari terakhir',
    ),
    (
      Icons.local_fire_department_outlined,
      'Menu apa yang paling laris?',
      'Lihat menu teratas di laporan',
      'Menu apa yang paling laris dalam 30 hari terakhir?',
    ),
    (
      Icons.local_offer_outlined,
      'Buat ide bundling menu',
      'Cari kombinasi menu untuk promosi',
      'Buat ide bundling menu dari menu terlaris',
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.state.hasBackend) {
        unawaited(widget.state.loadAiStatus());
      }
    });
  }

  @override
  void dispose() {
    _prompt.dispose();
    _promptFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
    state: widget.state,
    child: Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            children: [
              PageHeading(
                title: 'KlikMeja AI',
                subtitle: 'Asisten operasional restoranmu',
                trailing: IconButton(
                  tooltip: 'Mulai chat baru',
                  onPressed: () {
                    _prompt.clear();
                    _promptFocus.requestFocus();
                  },
                  icon: const Icon(Icons.add_comment_rounded, size: 19),
                  style: IconButton.styleFrom(
                    foregroundColor: KmColors.orangeDark,
                    backgroundColor: KmColors.soft,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _AiHeroCard(name: widget.state.currentUserName ?? 'Owner'),
              const SizedBox(height: 10),
              _AiQuotaCard(state: widget.state),
              const SizedBox(height: 22),
              _AiSectionTitle(title: 'Coba tanyakan'),
              const SizedBox(height: 10),
              for (var index = 0; index < _suggestions.length; index++) ...[
                if (index > 0) const SizedBox(height: 8),
                _AiPromptCard(
                  icon: _suggestions[index].$1,
                  title: _suggestions[index].$2,
                  subtitle: _suggestions[index].$3,
                  onTap: widget.state.aiLoading
                      ? null
                      : () => widget.state.askAi(
                          _suggestions[index].$4,
                          newSession: true,
                        ),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(child: _AiSectionTitle(title: 'Riwayat percakapan')),
                  if (widget.state.aiSessions.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => _confirmDeleteAll(context),
                      icon: const Icon(Icons.delete_sweep_outlined, size: 14),
                      label: const Text(
                        'Hapus semua',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: KmColors.red,
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              if (widget.state.aiHistoryError != null)
                _AiInlineNotice(text: widget.state.aiHistoryError!),
              _AiSessionHistory(
                state: widget.state,
                onDelete: (session) => _confirmDeleteSession(context, session),
              ),
            ],
          ),
        ),
        _AiComposer(
          controller: _prompt,
          focusNode: _promptFocus,
          hint: 'Tanyakan sesuatu...',
          enabled: !widget.state.aiLoading,
          onSend: _send,
        ),
      ],
    ),
  );

  void _send() {
    final prompt = _prompt.text.trim();
    if (prompt.isEmpty) {
      showKmMessage(context, 'Tulis pertanyaan terlebih dahulu.');
      return;
    }
    _prompt.clear();
    widget.state.askAi(prompt, newSession: true);
  }

  Future<void> _confirmDeleteAll(BuildContext context) async {
    final confirmed = await showAiConfirmDialog(
      context,
      title: 'Hapus semua riwayat?',
      message: 'Semua percakapan dengan KlikMeja AI akan dihapus dari perangkat ini.',
    );
    if (confirmed == true && mounted) widget.state.deleteAllAiHistory();
  }

  Future<void> _confirmDeleteSession(
    BuildContext context,
    AiChatSession session,
  ) async {
    final confirmed = await showAiConfirmDialog(
      context,
      title: 'Hapus percakapan?',
      message: 'Percakapan "${session.title}" akan dihapus dari riwayat.',
    );
    if (confirmed == true && mounted) {
      widget.state.deleteAiSession(session.id);
    }
  }
}

Future<bool?> showAiConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
}) => showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    title: Text(title, style: kmTitleStyle(size: 16)),
    content: Text(
      message,
      style: const TextStyle(color: KmColors.ink2, fontSize: 12, height: 1.5),
    ),
    actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, true),
        style: FilledButton.styleFrom(backgroundColor: KmColors.red),
        child: const Text('Hapus'),
      ),
    ],
  ),
);

String _aiTimeLabel(DateTime time) {
  final clock =
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  final now = DateTime.now();
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(time.year, time.month, time.day)).inDays;
  if (days < 2) return clock;
  return '${time.day}/${time.month} · $clock';
}

String _aiBucket(DateTime time, DateTime now) {
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(time.year, time.month, time.day)).inDays;
  if (days <= 0) return 'Hari ini';
  if (days == 1) return 'Kemarin';
  if (days <= 7) return '7 hari terakhir';
  return 'Lebih lama';
}

String _aiPlainPreview(String text) => text
    .replaceAll(RegExp(r'[#*`>_~]'), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

class _AiSectionTitle extends StatelessWidget {
  const _AiSectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) =>
      Text(title, style: kmTitleStyle(size: 15));
}

class _AiHeroCard extends StatelessWidget {
  const _AiHeroCard({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(15, 15, 15, 16),
    decoration: BoxDecoration(
      color: const Color(0xFF1F1B18),
      borderRadius: BorderRadius.circular(18),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFF3A2B22),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(
            child: KmClocheLogo(size: 28, darkSurface: true),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hai, $name',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              const Text(
                'Ada yang bisa aku bantu soal performa restoranmu?',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11.5,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

Future<void> showAiQuotaPopover(
  BuildContext context, {
  required GlobalKey anchorKey,
  required AppState state,
}) async {
  final remaining = state.aiUsageRemaining;
  final limit = state.aiUsageLimit;
  if (remaining == null || limit == null || limit <= 0) return;
  final used = state.aiUsageUsed ?? (limit - remaining).clamp(0, limit);
  final ratio = (remaining / limit).clamp(0.0, 1.0);
  final low = ratio <= 0.2;
  final accent = low ? KmColors.red : KmColors.orange;

  final renderBox = anchorKey.currentContext?.findRenderObject() as RenderBox?;
  final screenSize = MediaQuery.sizeOf(context);
  final anchorOffset = renderBox?.localToGlobal(Offset.zero) ??
      Offset(20, screenSize.height * 0.28);
  final anchorSize = renderBox?.size ?? const Size(330, 56);
  final popoverWidth = anchorSize.width >= 260
      ? anchorSize.width
      : (screenSize.width - 36.0).clamp(260.0, 354.0);
  final preferredTop = anchorOffset.dy + anchorSize.height + 8;
  final top = preferredTop + 170 > screenSize.height
      ? (anchorOffset.dy - 178).clamp(16.0, screenSize.height - 190.0)
      : preferredTop;
  final left = anchorOffset.dx.clamp(
    16.0,
    (screenSize.width - popoverWidth - 16.0).clamp(16.0, screenSize.width),
  );

  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Tutup detail kuota',
    barrierColor: Colors.black.withValues(alpha: 0.14),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, _, _) => Stack(
      children: [
        Positioned(
          top: top,
          left: left,
          width: popoverWidth,
          child: Material(
            color: Colors.transparent,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.84),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: KmColors.ink.withValues(alpha: 0.14),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: low
                                  ? const Color(0xFFFBEAEA)
                                  : KmColors.soft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.bolt_rounded,
                              size: 16,
                              color: accent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Detail kuota harian',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: KmColors.ink,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(dialogContext),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: KmColors.muted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 11),
                      Row(
                        children: [
                          _QuotaStatBox(
                            label: 'Tersisa',
                            value: '$remaining',
                            color: accent,
                          ),
                          const SizedBox(width: 7),
                          _QuotaStatBox(
                            label: 'Terpakai',
                            value: '$used',
                            color: KmColors.ink,
                          ),
                          const SizedBox(width: 7),
                          _QuotaStatBox(
                            label: 'Batas',
                            value: '$limit',
                            color: KmColors.ink2,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Permintaan tersisa akan direset otomatis setiap hari (UTC). Kuota ini dipakai bersama untuk seluruh pertanyaan KlikMeja AI.',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: KmColors.ink2,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          alignment: Alignment.topLeft,
          child: child,
        ),
      );
    },
  );
}

class _QuotaStatBox extends StatelessWidget {
  const _QuotaStatBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: KmColors.wash.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: KmColors.line),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              color: KmColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

class _AiQuotaCard extends StatefulWidget {
  const _AiQuotaCard({required this.state});

  final AppState state;

  @override
  State<_AiQuotaCard> createState() => _AiQuotaCardState();
}

class _AiQuotaCardState extends State<_AiQuotaCard> {
  final _cardKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final remaining = state.aiUsageRemaining;
    final limit = state.aiUsageLimit;
    if (remaining == null || limit == null || limit <= 0) {
      return const SizedBox.shrink();
    }
    final ratio = (remaining / limit).clamp(0.0, 1.0);
    final low = ratio <= 0.2;
    final accent = low ? KmColors.red : KmColors.orange;
    return Material(
      key: _cardKey,
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: () => showAiQuotaPopover(
          context,
          anchorKey: _cardKey,
          state: state,
        ),
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.fromLTRB(13, 10, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: KmColors.line),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.bolt_rounded, color: accent, size: 17),
                  const SizedBox(width: 7),
                  const Text(
                    'Kuota harian',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 5),
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 13.5,
                    color: KmColors.muted,
                  ),
                  const Spacer(),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    child: Text(
                      '$remaining / $limit',
                      key: ValueKey('$remaining-$limit'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Perbarui kuota',
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 28,
                    ),
                    onPressed: state.aiStatusLoading
                        ? null
                        : state.loadAiStatus,
                    icon: state.aiStatusLoading
                        ? const SizedBox.square(
                            dimension: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.refresh_rounded,
                            size: 15,
                            color: KmColors.muted,
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: ratio),
                  duration: const Duration(milliseconds: 380),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => LinearProgressIndicator(
                    value: value,
                    minHeight: 5.5,
                    backgroundColor: KmColors.soft,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiQuotaChip extends StatefulWidget {
  const _AiQuotaChip({required this.state});

  final AppState state;

  @override
  State<_AiQuotaChip> createState() => _AiQuotaChipState();
}

class _AiQuotaChipState extends State<_AiQuotaChip> {
  final _chipKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final remaining = state.aiUsageRemaining;
    final limit = state.aiUsageLimit;
    if (remaining == null || limit == null || limit <= 0) {
      return const SizedBox.shrink();
    }
    final low = remaining / limit <= 0.2;
    return GestureDetector(
      key: _chipKey,
      onTap: () => showAiQuotaPopover(
        context,
        anchorKey: _chipKey,
        state: state,
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        child: KeyedSubtree(
          key: ValueKey('quota-$remaining-$limit'),
          child: KmPill(
            label: 'Kuota harian: $remaining/$limit',
            background: low ? const Color(0xFFFBEAEA) : KmColors.soft,
            foreground: low ? KmColors.red : KmColors.orangeDark,
            dot: low ? KmColors.red : KmColors.orange,
          ),
        ),
      ),
    );
  }
}

class _AiPromptCard extends StatelessWidget {
  const _AiPromptCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => KmCard(
    onTap: onTap,
    padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
    child: Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: KmColors.soft,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: KmColors.orangeDark, size: 18),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: KmColors.muted, fontSize: 10.5),
              ),
            ],
          ),
        ),
        const Icon(
          Icons.arrow_forward_ios_rounded,
          size: 14,
          color: KmColors.muted,
        ),
      ],
    ),
  );
}

class _AiInlineNotice extends StatelessWidget {
  const _AiInlineNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: const TextStyle(color: KmColors.red, fontSize: 10.5),
    ),
  );
}

class _AiSessionHistory extends StatelessWidget {
  const _AiSessionHistory({required this.state, required this.onDelete});

  final AppState state;
  final ValueChanged<AiChatSession> onDelete;

  static const _buckets = [
    'Hari ini',
    'Kemarin',
    '7 hari terakhir',
    'Lebih lama',
  ];

  @override
  Widget build(BuildContext context) {
    if (state.aiSessions.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
        decoration: BoxDecoration(
          color: KmColors.soft.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: KmColors.line),
        ),
        child: const Column(
          children: [
            Icon(Icons.forum_outlined, size: 28, color: KmColors.orangeDark),
            SizedBox(height: 9),
            Text(
              'Belum ada percakapan',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 4),
            Text(
              'Pilih pertanyaan di atas atau ketik pesanmu untuk mulai.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: KmColors.muted,
                fontSize: 10.5,
                height: 1.45,
              ),
            ),
          ],
        ),
      );
    }

    final now = DateTime.now();
    final grouped = <String, List<AiChatSession>>{
      for (final bucket in _buckets) bucket: <AiChatSession>[],
    };
    for (final session in state.aiSessions) {
      grouped[_aiBucket(session.updatedAt, now)]!.add(session);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final bucket in _buckets) ...[
          if (grouped[bucket]!.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(
                bucket,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: KmColors.muted,
                ),
              ),
            ),
            for (var index = 0; index < grouped[bucket]!.length; index++) ...[
              if (index > 0) const SizedBox(height: 8),
              _AiSessionCard(
                session: grouped[bucket]![index],
                isActiveLoading: state.aiLoading &&
                    state.aiActiveSessionId == grouped[bucket]![index].id,
                onTap: () => state.openAiSession(grouped[bucket]![index].id),
                onDelete: () => onDelete(grouped[bucket]![index]),
              ),
            ],
            const SizedBox(height: 14),
          ],
        ],
      ],
    );
  }
}

class _AiSessionCard extends StatelessWidget {
  const _AiSessionCard({
    required this.session,
    required this.onTap,
    required this.onDelete,
    this.isActiveLoading = false,
  });

  final AiChatSession session;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final bool isActiveLoading;

  @override
  Widget build(BuildContext context) {
    final last = session.turns.isEmpty ? null : session.turns.last;
    final pending =
        isActiveLoading &&
        last != null &&
        last.error == null &&
        last.answer == null;
    final interrupted =
        !isActiveLoading &&
        last != null &&
        last.error == null &&
        last.answer == null;
    final failed = last?.error != null || interrupted;
    final preview = last == null
        ? 'Belum ada pesan'
        : last.error != null
        ? last.error!
        : interrupted
        ? 'Permintaan sebelumnya terhenti. Ketuk Coba lagi.'
        : last.answer != null
        ? _aiPlainPreview(last.answer!)
        : 'Sedang menganalisis...';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(11, 10, 5, 10),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: failed
                      ? const Color(0xFFFBEAEA)
                      : pending
                      ? KmColors.soft
                      : const Color(0xFFF4F1EC),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  failed
                      ? Icons.error_outline_rounded
                      : Icons.chat_bubble_outline_rounded,
                  size: 18,
                  color: failed
                      ? KmColors.red
                      : pending
                      ? KmColors.orange
                      : KmColors.ink2,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: KmColors.muted,
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Text(
                          _aiTimeLabel(session.updatedAt),
                          style: const TextStyle(
                            color: KmColors.muted,
                            fontSize: 9.5,
                          ),
                        ),
                        const Text(
                          ' · ',
                          style: TextStyle(
                            color: KmColors.muted,
                            fontSize: 9.5,
                          ),
                        ),
                        Text(
                          '${session.turns.length} pesan',
                          style: const TextStyle(
                            color: KmColors.muted,
                            fontSize: 9.5,
                          ),
                        ),
                        if (failed || pending) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: failed
                                  ? const Color(0xFFFBEAEA)
                                  : KmColors.soft,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              failed ? 'Perlu diulang' : 'Menjawab',
                              style: TextStyle(
                                color: failed
                                    ? KmColors.red
                                    : KmColors.orangeDark,
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus percakapan',
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 32,
                  height: 32,
                ),
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 17,
                  color: KmColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AiComposer extends StatelessWidget {
  const _AiComposer({
    required this.controller,
    required this.hint,
    required this.enabled,
    required this.onSend,
    this.focusNode,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 9, 16, 11),
    decoration: const BoxDecoration(
      color: KmColors.wash,
      border: Border(top: BorderSide(color: KmColors.line)),
    ),
    child: Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: KmColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A1C1917),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 2, 5, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              enabled: enabled,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              style: const TextStyle(fontSize: 12.5, height: 1.4),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(
                  fontSize: 12.5,
                  color: KmColors.muted,
                ),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton.filled(
            onPressed: enabled ? onSend : null,
            icon: const Icon(Icons.arrow_upward_rounded, size: 20),
            style: IconButton.styleFrom(
              backgroundColor: KmColors.orange,
              disabledBackgroundColor: KmColors.line,
              foregroundColor: Colors.white,
              disabledForegroundColor: KmColors.muted,
              minimumSize: const Size(38, 38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _AiAvatar extends StatelessWidget {
  const _AiAvatar({this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xFF1F1B18),
      borderRadius: BorderRadius.circular(size * 0.36),
    ),
    child: Center(
      child: KmClocheLogo(size: size * 0.72, darkSurface: true),
    ),
  );
}

class _AiMessageTurn extends StatelessWidget {
  const _AiMessageTurn({
    required this.turn,
    required this.isLoading,
    required this.onRetry,
    this.onCancel,
    this.animateTyping = false,
    this.onTypingTick,
    this.onTypingComplete,
  });

  final AiConversation turn;
  final bool isLoading;
  final VoidCallback? onRetry;
  final VoidCallback? onCancel;
  final bool animateTyping;
  final VoidCallback? onTypingTick;
  final VoidCallback? onTypingComplete;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: const BoxDecoration(
              color: KmColors.soft,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(5),
              ),
            ),
            child: Text(
              turn.prompt,
              style: const TextStyle(
                color: KmColors.ink,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _AiAvatar(),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 2, bottom: 5),
                  child: Text(
                    'KlikMeja AI',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: KmColors.muted,
                    ),
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: KmColors.line),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(5),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: _AiMessageBody(
                    turn: turn,
                    isLoading: isLoading,
                    onRetry: onRetry,
                    onCancel: onCancel,
                    animateTyping: animateTyping,
                    onTypingTick: onTypingTick,
                    onTypingComplete: onTypingComplete,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ],
  );
}

class _AiMessageBody extends StatelessWidget {
  const _AiMessageBody({
    required this.turn,
    required this.isLoading,
    required this.onRetry,
    this.onCancel,
    this.animateTyping = false,
    this.onTypingTick,
    this.onTypingComplete,
  });

  final AiConversation turn;
  final bool isLoading;
  final VoidCallback? onRetry;
  final VoidCallback? onCancel;
  final bool animateTyping;
  final VoidCallback? onTypingTick;
  final VoidCallback? onTypingComplete;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return KmAiThinkingIndicator(onCancel: onCancel);
    }
    if (turn.error != null || turn.answer == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            turn.error ?? 'Jawaban belum tersimpan.',
            style: TextStyle(
              color: turn.error != null ? KmColors.red : KmColors.muted,
              fontSize: 11.5,
              height: 1.5,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 14),
              label: const Text('Coba lagi'),
              style: TextButton.styleFrom(
                foregroundColor: KmColors.orangeDark,
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
            ),
          ),
        ],
      );
    }
    if (animateTyping) {
      return _AiTypewriterMarkdown(
        key: ValueKey('typewriter-${turn.id}'),
        data: turn.answer!,
        onTick: onTypingTick,
        onComplete: onTypingComplete,
      );
    }
    return _AiMarkdown(data: turn.answer!);
  }
}

/// Smooth progressive typewriter reveal for newly arrived AI answers.
/// Tapping anywhere on the text immediately reveals the full answer.
class _AiTypewriterMarkdown extends StatefulWidget {
  const _AiTypewriterMarkdown({
    required this.data,
    this.onTick,
    this.onComplete,
    super.key,
  });

  final String data;
  final VoidCallback? onTick;
  final VoidCallback? onComplete;

  @override
  State<_AiTypewriterMarkdown> createState() => _AiTypewriterMarkdownState();
}

class _AiTypewriterMarkdownState extends State<_AiTypewriterMarkdown> {
  Timer? _timer;
  int _visibleLength = 0;
  bool _cursorVisible = true;
  int _ticks = 0;

  @override
  void initState() {
    super.initState();
    if (widget.data.isEmpty) {
      _finish();
      return;
    }
    final step = (widget.data.length / 95).ceil().clamp(2, 12);
    _timer = Timer.periodic(const Duration(milliseconds: 20), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _ticks++;
      final next = (_visibleLength + step).clamp(0, widget.data.length);
      setState(() {
        _visibleLength = next;
        if (_ticks % 12 == 0) _cursorVisible = !_cursorVisible;
      });
      if (_ticks % 6 == 0) widget.onTick?.call();
      if (next >= widget.data.length) {
        timer.cancel();
        _finish();
      }
    });
  }

  void _finish() {
    _timer?.cancel();
    _timer = null;
    if (mounted) {
      setState(() {
        _visibleLength = widget.data.length;
        _cursorVisible = false;
      });
    }
    widget.onComplete?.call();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = _visibleLength >= widget.data.length;
    final partial = done
        ? widget.data
        : widget.data.substring(0, _visibleLength);
    final display = !done && _cursorVisible ? '$partial▌' : partial;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: done ? null : _finish,
      child: _AiMarkdown(data: display),
    );
  }
}

class _AiMarkdown extends StatelessWidget {
  const _AiMarkdown({required this.data});

  final String data;

  @override
  Widget build(BuildContext context) => MarkdownBody(
    data: data,
    styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
      p: const TextStyle(color: KmColors.ink2, fontSize: 12, height: 1.55),
      h1: kmTitleStyle(size: 15),
      h2: kmTitleStyle(size: 13.5),
      h3: kmTitleStyle(size: 12.5),
      listBullet: const TextStyle(color: KmColors.orange, fontSize: 12),
      code: const TextStyle(
        color: KmColors.ink2,
        backgroundColor: KmColors.soft,
        fontSize: 11,
      ),
      blockSpacing: 9,
      listIndent: 14,
    ),
  );
}

class AiResultScreen extends StatefulWidget {
  const AiResultScreen({required this.state, required this.screen, super.key});

  final AppState state;
  final AppScreen screen;

  @override
  State<AiResultScreen> createState() => _AiResultScreenState();
}

class _AiResultScreenState extends State<AiResultScreen> {
  final _followUp = TextEditingController();
  final _historyScroll = ScrollController();
  int _lastTurnCount = 0;
  String? _lastSessionId;
  bool _wasLoading = false;
  String? _typingTurnId;

  AppState get state => widget.state;
  AppScreen get screen => widget.screen;
  AiChatSession? get session => state.activeAiSession;

  @override
  void initState() {
    super.initState();
    _lastTurnCount = session?.turns.length ?? 0;
    _lastSessionId = session?.id;
    _wasLoading = state.aiLoading;
    if (state.hasBackend) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(state.loadAiStatus());
      });
    }
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToLatest(animated: false),
    );
  }

  @override
  void didUpdateWidget(covariant AiResultScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = session;
    final turnCount = current?.turns.length ?? 0;
    final sessionChanged = current?.id != _lastSessionId;
    final countGrew = turnCount > _lastTurnCount;
    final answerArrived = _wasLoading && !state.aiLoading;
    if (sessionChanged) {
      _typingTurnId = null;
    } else if (answerArrived &&
        current != null &&
        current.turns.isNotEmpty &&
        current.turns.last.answer != null &&
        current.turns.last.error == null) {
      _typingTurnId = current.turns.last.id;
    }
    _lastSessionId = current?.id;
    _lastTurnCount = turnCount;
    _wasLoading = state.aiLoading;
    if (sessionChanged || countGrew || answerArrived) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToLatest(animated: !sessionChanged),
      );
    }
  }

  void _scrollToLatest({bool animated = true}) {
    if (!_historyScroll.hasClients) return;
    final target = _historyScroll.position.maxScrollExtent;
    if (!animated) {
      _historyScroll.jumpTo(target);
      return;
    }
    _historyScroll.animateTo(
      target,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _followUp.dispose();
    _historyScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = session;
    if (current == null) {
      return AppScaffold(
        state: state,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.forum_outlined, size: 36, color: KmColors.muted),
              const SizedBox(height: 10),
              const Text(
                'Percakapan tidak ditemukan',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              KmPrimaryButton(
                label: 'Kembali ke KlikMeja AI',
                onPressed: () => state.navigate(AppScreen.ai),
              ),
            ],
          ),
        ),
      );
    }

    final hasQuota =
        state.aiUsageRemaining != null &&
        state.aiUsageLimit != null &&
        state.aiUsageLimit! > 0;
    final isReview = screen == AppScreen.aiReviews;
    final lastTurn = current.turns.isEmpty ? null : current.turns.last;
    final showChips =
        state.hasBackend && !state.aiLoading && lastTurn?.answer != null;

    return AppScaffold(
      state: state,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: KmColors.line)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Kembali ke KlikMeja AI',
                      onPressed: () => state.navigate(AppScreen.ai),
                      icon: const Icon(Icons.arrow_back_rounded),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 34,
                        height: 34,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const _AiAvatar(size: 34),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${current.turns.length} pesan · ${_aiTimeLabel(current.updatedAt)}',
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: KmColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Mulai chat baru',
                      onPressed: state.startNewAiChat,
                      icon: const Icon(Icons.add_comment_rounded, size: 18),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      color: KmColors.orangeDark,
                    ),
                    IconButton(
                      tooltip: 'Hapus percakapan',
                      onPressed: () => _confirmDelete(context, current),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      color: KmColors.muted,
                    ),
                  ],
                ),
                if (hasQuota) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _AiQuotaChip(state: state),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              controller: _historyScroll,
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
              children: [
                if (state.aiHistoryError != null)
                  _AiInlineNotice(text: state.aiHistoryError!),
                if (current.turns.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 60),
                    child: Center(
                      child: Text(
                        'Ketik pertanyaan untuk memulai percakapan.',
                        style: TextStyle(color: KmColors.muted, fontSize: 11.5),
                      ),
                    ),
                  )
                else
                  for (
                    var index = 0;
                    index < current.turns.length;
                    index++
                  ) ...[
                    if (index > 0) const SizedBox(height: 18),
                    _AiMessageTurn(
                      turn: current.turns[index],
                      isLoading:
                          state.aiLoading && index == current.turns.length - 1,
                      onCancel: state.cancelAiRequest,
                      animateTyping:
                          _typingTurnId == current.turns[index].id &&
                          !state.aiLoading,
                      onTypingTick: () => _scrollToLatest(animated: false),
                      onTypingComplete: () {
                        if (mounted &&
                            _typingTurnId == current.turns[index].id) {
                          setState(() => _typingTurnId = null);
                        }
                        _scrollToLatest(animated: true);
                      },
                      onRetry: state.aiLoading
                          ? null
                          : () => state.retryAiTurn(current.turns[index].id),
                    ),
                  ],
                if (!state.hasBackend) const SizedBox(height: 14),
                if (!state.hasBackend && isReview)
                  ..._reviewInsights(context)
                else if (!state.hasBackend && screen == AppScreen.aiSales)
                  ..._salesInsights(context)
                else if (!state.hasBackend)
                  ..._summaryInsights(context),
                if (showChips) ...[
                  const SizedBox(height: 22),
                  Text('Lanjutkan dengan', style: kmTitleStyle(size: 13)),
                  const SizedBox(height: 9),
                  Wrap(
                    spacing: 7,
                    runSpacing: 7,
                    children: isReview
                        ? [
                            _followUpChip(
                              context,
                              'Analisis penjualan minggu ini',
                              () =>
                                  state.askAi('Analisis penjualan minggu ini'),
                            ),
                            _followUpChip(
                              context,
                              'Kelola menu terlaris',
                              () => state.navigate(AppScreen.menu),
                            ),
                          ]
                        : [
                            _followUpChip(
                              context,
                              'Ide bundling menu',
                              () => state.askAi(
                                'Buat ide bundling menu dari menu terlaris',
                              ),
                            ),
                            _followUpChip(
                              context,
                              'Buka laporan lengkap',
                              () => state.navigate(AppScreen.report),
                            ),
                          ],
                  ),
                ],
              ],
            ),
          ),
          _AiComposer(
            controller: _followUp,
            hint: 'Tanyakan lanjutan...',
            enabled: !state.aiLoading,
            onSend: _send,
          ),
        ],
      ),
    );
  }

  void _send() {
    final prompt = _followUp.text.trim();
    if (prompt.isEmpty) {
      showKmMessage(context, 'Tulis pertanyaan lanjutan terlebih dahulu.');
      return;
    }
    _followUp.clear();
    state.askAi(prompt);
  }

  Future<void> _confirmDelete(
    BuildContext context,
    AiChatSession current,
  ) async {
    final confirmed = await showAiConfirmDialog(
      context,
      title: 'Hapus percakapan?',
      message: 'Percakapan "${current.title}" akan dihapus dari riwayat.',
    );
    if (confirmed == true && mounted) state.deleteAiSession(current.id);
  }

  List<Widget> _reviewInsights(BuildContext context) => [
    _InsightCard(
      icon: Icons.favorite_border,
      title: 'Yang disukai pelanggan',
      body: 'Rasa makanan, keramahan staf, dan suasana resto.',
      color: const Color(0xFFEAF5EE),
    ),
    const SizedBox(height: 9),
    _InsightCard(
      icon: Icons.lightbulb_outline,
      title: 'Peluang perbaikan',
      body: 'Tambah satu staf di area layanan untuk mempercepat pesanan jam ramai.',
      color: KmColors.soft,
    ),
  ];

  List<Widget> _salesInsights(BuildContext context) => [
    _InsightCard(
      icon: Icons.local_fire_department_outlined,
      title: 'Menu paling laris',
      body: 'Nasi Goreng Kampung terjual 128 porsi pada periode ini.',
      color: KmColors.soft,
    ),
    const SizedBox(height: 9),
    _InsightCard(
      icon: Icons.trending_up,
      title: 'Rekomendasi',
      body: 'Tawarkan paket nasi goreng dan es teh pukul 17.00–20.00.',
      color: const Color(0xFFEAF5EE),
    ),
  ];

  List<Widget> _summaryInsights(BuildContext context) => [
    _InsightCard(
      icon: Icons.payments_outlined,
      title: 'Penjualan',
      body: 'Total hari ini Rp 2.480.000 · naik 12,8%.',
      color: KmColors.soft,
    ),
    const SizedBox(height: 9),
    _InsightCard(
      icon: Icons.star_outline_rounded,
      title: 'Kepuasan pelanggan',
      body: 'Rating 4,8 dari 128 ulasan pelanggan.',
      color: const Color(0xFFEAF5EE),
    ),
  ];

  Widget _followUpChip(
    BuildContext context,
    String label,
    VoidCallback onTap,
  ) => ActionChip(
    label: Text(
      label,
      style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500),
    ),
    onPressed: onTap,
    backgroundColor: Colors.white,
    side: const BorderSide(color: KmColors.line),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    visualDensity: VisualDensity.compact,
  );
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.color,
  });

  final IconData icon;
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) => KmCard(
    color: color,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: KmColors.orange, size: 18),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                body,
                style: const TextStyle(
                  color: KmColors.ink2,
                  fontSize: 9,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
