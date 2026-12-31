import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class TablesScreen extends StatelessWidget {
  const TablesScreen({required this.state, super.key});

  final AppState state;

  @override
  Widget build(BuildContext context) => AppScaffold(
    state: state,
    showNav: false,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: PageHeading(
            title: 'Meja & QR',
            subtitle: '${state.restaurantTables.length} meja',
            onBack: () => state.navigate(AppScreen.profile),
            trailing: state.canManageRestaurant
                ? IconButton.filled(
                    tooltip: 'Tambah meja',
                    onPressed: () => _editTable(context),
                    icon: const Icon(Icons.add_rounded),
                    style: IconButton.styleFrom(
                      backgroundColor: KmColors.orange,
                      foregroundColor: Colors.white,
                    ),
                  )
                : null,
          ),
        ),
        Expanded(
          child: state.restaurantTables.isEmpty
              ? EmptyState(
                  title: 'Belum ada meja',
                  description:
                      'Tambahkan meja untuk membuat QR stabil bagi tiap meja.',
                  icon: Icons.table_restaurant_outlined,
                  actionLabel: state.canManageRestaurant ? 'Tambah meja' : null,
                  onAction: state.canManageRestaurant
                      ? () => _editTable(context)
                      : null,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  itemCount: state.restaurantTables.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 9),
                  itemBuilder: (context, index) {
                    final table = state.restaurantTables[index];
                    return KmCard(
                      onTap: () => _showQr(context, table),
                      padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.table_restaurant_outlined,
                            color: KmColors.ink2,
                            size: 21,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  table.name,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 1),
                                const Text(
                                  'Ketuk untuk tampilkan QR',
                                  style: TextStyle(
                                    color: KmColors.muted,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tampilkan QR',
                            onPressed: () => _showQr(context, table),
                            icon: const Icon(
                              Icons.qr_code_2_rounded,
                              color: KmColors.orangeDark,
                            ),
                          ),
                          if (state.canManageRestaurant)
                            PopupMenuButton<String>(
                              tooltip: 'Opsi meja',
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  KmRadii.control,
                                ),
                              ),
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  await _editTable(context, table: table);
                                } else if (value == 'delete') {
                                  try {
                                    await state.deleteTable(table.id);
                                  } catch (error) {
                                    if (context.mounted) {
                                      showKmMessage(context, error.toString());
                                    }
                                  }
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Ubah nama'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Hapus meja'),
                                ),
                              ],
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

  Future<void> _editTable(
    BuildContext context, {
    RestaurantTable? table,
  }) async {
    final name = await showKmTextInputDialog(
      context,
      title: table == null ? 'Tambah meja' : 'Ubah nama meja',
      initialValue: table?.name ?? '',
      labelText: 'Nama meja',
      hintText: 'Contoh: Meja 08',
    );
    if (name == null || name.isEmpty) return;
    try {
      if (table == null) {
        await state.addTable(name);
      } else {
        await state.renameTable(table.id, name);
      }
    } catch (error) {
      if (context.mounted) showKmMessage(context, error.toString());
    }
  }

  void _showQr(BuildContext context, RestaurantTable table) {
    final restaurant = Uri.encodeComponent(
      state.currentRestaurantSlug ?? 'restoran',
    );
    final route =
        'https://klikmeja.app/order/$restaurant?table=${table.qrToken}';
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
          width: 320,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('QR ${table.name}', style: kmTitleStyle(size: 20)),
                const SizedBox(height: 12),
                SizedBox.square(
                  dimension: 220,
                  child: QrImageView(data: route),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Halaman pemesanan pelanggan segera hadir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: KmColors.muted,
                    fontSize: 11.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: route));
                    if (context.mounted) {
                      Navigator.pop(context);
                      showKmMessage(context, 'Tautan QR disalin.');
                    }
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Salin tautan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
