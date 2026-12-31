import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.state, super.key});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final isOwner = state.role == UserRole.owner;
    final roleLabel = state.hasBackend
        ? switch (state.currentMembershipRole) {
            'owner' => 'Owner',
            'manager' => 'Manager',
            'cashier' => 'Kasir',
            'kitchen' => 'Kitchen',
            'waiter' => 'Waiter',
            _ => 'Karyawan',
          }
        : isOwner
        ? 'Owner'
        : 'Karyawan';
    final displayName = state.hasBackend
        ? state.currentUserName ?? 'Pengguna'
        : isOwner
        ? 'Bagas Prasetya'
        : 'Dimas Aryo';
    final initials = displayName
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    return AppScaffold(
      state: state,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 22),
        children: [
          PageHeading(
            title: 'Profil',
            subtitle: isOwner ? 'Akun pemilik resto' : 'Akun karyawan',
            onBack: isOwner ? () => state.navigate(AppScreen.home) : null,
          ),
          const SizedBox(height: 18),
          Column(
            children: [
              GestureDetector(
                onTap: () => _showAvatarPicker(context, state),
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: isOwner ? KmColors.ink : KmColors.orange,
                      backgroundImage: state.currentUserAvatarBytes != null
                          ? MemoryImage(state.currentUserAvatarBytes!)
                          : state.currentUserAvatar != null &&
                                state.currentUserAvatar!.isNotEmpty
                          ? NetworkImage(state.currentUserAvatar!)
                                as ImageProvider
                          : null,
                      child:
                          state.currentUserAvatarBytes != null ||
                              (state.currentUserAvatar != null &&
                                  state.currentUserAvatar!.isNotEmpty)
                          ? null
                          : Text(
                              initials,
                              style: kmTitleStyle(size: 25)
                                  .copyWith(color: Colors.white),
                            ),
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: KmColors.orange,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2.5),
                        ),
                        child: const Icon(
                          Icons.camera_alt_rounded,
                          size: 14,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 11),
              Text(displayName, style: kmTitleStyle(size: 22)),
              const SizedBox(height: 6),
              KmTag(
                label: roleLabel,
                background: KmColors.soft,
                foreground: KmColors.orangeDark,
              ),
            ],
          ),
          const SizedBox(height: 18),
          KmCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                _ProfileInfo(
                  icon: Icons.mail_outline,
                  label: 'Email',
                  value:
                      state.currentUserEmail ??
                      (isOwner ? 'owner@klikmeja.id' : 'dimas@klikmeja.id'),
                ),
                if (state.hasBackend) ...[
                  const Divider(height: 1, color: KmColors.line),
                  _ProfileInfo(
                    icon: Icons.storefront_outlined,
                    label: 'Restoran',
                    value: state.currentRestaurantName ?? 'Restoran aktif',
                  ),
                ] else ...[
                  const Divider(height: 1, color: KmColors.line),
                  _ProfileInfo(
                    icon: Icons.phone_outlined,
                    label: 'No. HP',
                    value: isOwner ? '0812-2345-6789' : '0812-2745-8890',
                  ),
                  const Divider(height: 1, color: KmColors.line),
                  _ProfileInfo(
                    icon: Icons.access_time_rounded,
                    label: 'Shift hari ini',
                    value: isOwner
                        ? 'Sepanjang hari'
                        : 'Shift Sore · 14.00–22.00',
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (isOwner) ...[
            const Padding(
              padding: EdgeInsets.only(left: 2, bottom: 8),
              child: Text(
                'Manajemen restoran',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: KmColors.muted,
                ),
              ),
            ),
            KmCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _ProfileActionRow(
                    icon: Icons.people_outline_rounded,
                    title: 'Kelola Karyawan',
                    subtitle: 'Akun, jabatan, dan shift tim',
                    onTap: () => state.navigate(AppScreen.employees),
                  ),
                  const Divider(height: 1, indent: 48, color: KmColors.line),
                  _ProfileActionRow(
                    icon: Icons.table_restaurant_outlined,
                    title: 'Meja & QR',
                    subtitle: 'Kelola meja dan kode QR',
                    onTap: () => state.navigate(AppScreen.tables),
                  ),
                  const Divider(height: 1, indent: 48, color: KmColors.line),
                  _ProfileActionRow(
                    icon: Icons.storefront_outlined,
                    title: 'Profil Restoran',
                    subtitle: 'Nama, kontak, alamat, dan logo',
                    onTap: () => showRestaurantEditor(context, state),
                  ),
                ],
              ),
            ),
          ] else ...[
            KmCard(
              padding: EdgeInsets.zero,
              child: _ProfileActionRow(
                icon: Icons.restaurant_menu_rounded,
                title: state.canManageRestaurant
                    ? 'Kelola Menu'
                    : 'Daftar Menu',
                subtitle: state.canManageRestaurant
                    ? 'Atur ketersediaan dan tambah menu'
                    : 'Lihat daftar menu dan status stok',
                onTap: () => state.navigate(AppScreen.menu),
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(6, 12, 6, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline, color: KmColors.muted, size: 15),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Laporan, ulasan, dan KlikMeja AI hanya tersedia untuk Owner.',
                      style: TextStyle(color: KmColors.muted, fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () async {
              final shouldLogout = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Keluar dari akun?'),
                  content: const Text('Kamu bisa masuk kembali kapan saja.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Batal'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Keluar'),
                    ),
                  ],
                ),
              );
              if (shouldLogout == true) await state.signOut();
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Keluar'),
            style: OutlinedButton.styleFrom(
              foregroundColor: KmColors.red,
              side: const BorderSide(color: Color(0xFFF0D5D2)),
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(KmRadii.control),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showAvatarPicker(BuildContext context, AppState state) async {
  final hasAvatar =
      state.currentUserAvatarBytes != null ||
      (state.currentUserAvatar != null && state.currentUserAvatar!.isNotEmpty);
  final action = await showModalBottomSheet<String>(
    context: context,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: KmColors.line,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 14),
            Text('Foto profil', style: kmTitleStyle(size: 18)),
            const SizedBox(height: 8),
            ListTile(
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: KmColors.soft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.photo_library_outlined,
                  color: KmColors.orangeDark,
                ),
              ),
              title: const Text(
                'Pilih dari galeri',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              onTap: () => Navigator.pop(sheetContext, 'pick'),
            ),
            if (hasAvatar)
              ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBEAEA),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: KmColors.red,
                  ),
                ),
                title: const Text(
                  'Hapus foto profil',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: KmColors.red,
                  ),
                ),
                onTap: () => Navigator.pop(sheetContext, 'remove'),
              ),
          ],
        ),
      ),
    ),
  );
  if (action == 'remove') {
    await state.removeUserAvatar();
    if (context.mounted) showKmMessage(context, 'Foto profil dihapus.');
    return;
  }
  if (action != 'pick') return;
  try {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      maxHeight: 600,
      imageQuality: 82,
    );
    if (file == null) return;
    await state.updateUserAvatar(file);
    if (context.mounted) showKmMessage(context, 'Foto profil diperbarui.');
  } catch (error) {
    if (context.mounted) showKmMessage(context, error.toString());
  }
}

Future<void> showRestaurantEditor(BuildContext context, AppState state) =>
    showDialog<void>(
      context: context,
      builder: (_) => _RestaurantEditorDialog(state: state),
    );

class _RestaurantEditorDialog extends StatefulWidget {
  const _RestaurantEditorDialog({required this.state});

  final AppState state;

  @override
  State<_RestaurantEditorDialog> createState() =>
      _RestaurantEditorDialogState();
}

class _RestaurantEditorDialogState extends State<_RestaurantEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  String? _logoUrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: widget.state.currentRestaurantName ?? '',
    );
    _phone = TextEditingController(
      text: widget.state.currentRestaurantPhone ?? '',
    );
    _address = TextEditingController(
      text: widget.state.currentRestaurantAddress ?? '',
    );
    _logoUrl = widget.state.currentRestaurantLogo;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    title: Text('Profil restoran', style: kmTitleStyle(size: 18)),
    content: Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_logoUrl != null) ...[
              CircleAvatar(
                radius: 34,
                backgroundImage: NetworkImage(_logoUrl!),
              ),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Nama restoran'),
              validator: (value) =>
                  value?.trim().isEmpty == true ? 'Nama wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Telepon'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _address,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Alamat'),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _saving
                  ? null
                  : () async {
                      try {
                        final file = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          maxWidth: 1000,
                          maxHeight: 1000,
                          imageQuality: 85,
                        );
                        if (file != null && mounted) {
                          final uploaded = await widget.state
                              .uploadRestaurantImage(file, logo: true);
                          if (mounted) setState(() => _logoUrl = uploaded);
                        }
                      } catch (error) {
                        if (context.mounted) {
                          showKmMessage(context, error.toString());
                        }
                      }
                    },
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Pilih / unggah logo'),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        onPressed: _saving
            ? null
            : () async {
                if (!(_formKey.currentState?.validate() ?? false)) return;
                setState(() => _saving = true);
                try {
                  await widget.state.saveRestaurant(
                    name: _name.text,
                    phone: _phone.text,
                    address: _address.text,
                  );
                  if (context.mounted) Navigator.pop(context);
                } catch (error) {
                  if (context.mounted) {
                    showKmMessage(context, error.toString());
                  }
                } finally {
                  if (mounted) setState(() => _saving = false);
                }
              },
        style: FilledButton.styleFrom(
          backgroundColor: KmColors.orange,
          foregroundColor: Colors.white,
        ),
        child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
      ),
    ],
  );
}

class _ProfileInfo extends StatelessWidget {
  const _ProfileInfo({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(14),
    child: Row(
      children: [
        Icon(icon, size: 18, color: KmColors.muted),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: KmColors.muted, fontSize: 11),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProfileActionRow extends StatelessWidget {
  const _ProfileActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(KmRadii.card),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: KmColors.ink2, size: 21),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: KmColors.ink,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: const TextStyle(color: KmColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: KmColors.muted),
        ],
      ),
    ),
  );
}
