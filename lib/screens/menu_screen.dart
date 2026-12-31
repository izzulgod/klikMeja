import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({required this.state, super.key});

  final AppState state;

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.state.filteredMenu
        .where((item) => item.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return AppScaffold(
      state: widget.state,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              children: [
                PageHeading(
                  title: 'Kelola Menu',
                  subtitle: '${widget.state.menuItems.length} menu tersedia',
                  trailing: widget.state.canManageRestaurant
                      ? IconButton.filled(
                          tooltip: 'Tambah menu',
                          onPressed: () => widget.state.startMenuEdit(null),
                          icon: const Icon(Icons.add_rounded),
                          style: IconButton.styleFrom(
                            backgroundColor: KmColors.orange,
                            foregroundColor: Colors.white,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _search,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              _search.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                    hintText: 'Cari menu...',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 38,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: ['Semua', ...widget.state.menuCategories]
                              .map((category) {
                                final selected =
                                    widget.state.menuFilter == category;
                                return GestureDetector(
                                  onLongPress:
                                      category == 'Semua' ||
                                          const {
                                            'Makanan',
                                            'Minuman',
                                            'Camilan',
                                          }.contains(category) ||
                                          !widget.state.canManageRestaurant
                                      ? null
                                      : () => _deleteCategory(category),
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 7),
                                    child: ChoiceChip(
                                      label: Text(category),
                                      selected: selected,
                                      onSelected: (_) =>
                                          widget.state.setMenuFilter(category),
                                      selectedColor: KmColors.espresso,
                                      backgroundColor: Colors.white,
                                      labelStyle: TextStyle(
                                        color: selected
                                            ? Colors.white
                                            : KmColors.ink2,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      showCheckmark: false,
                                      side: BorderSide(
                                        color: selected
                                            ? KmColors.espresso
                                            : KmColors.line,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          KmRadii.chip,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              })
                              .toList(),
                        ),
                      ),
                    ),
                    if (widget.state.canManageRestaurant) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Tambah kategori',
                        onPressed: _addCategory,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: KmColors.line),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(KmRadii.chip),
                          ),
                        ),
                        icon: const Icon(
                          Icons.create_new_folder_outlined,
                          size: 19,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    title: 'Menu tidak ditemukan',
                    description: _query.isNotEmpty
                        ? 'Tidak ada menu yang cocok dengan "$_query".'
                        : 'Belum ada menu di kategori ini.',
                    icon: Icons.search_off_rounded,
                    actionLabel: _query.isNotEmpty
                        ? 'Hapus pencarian'
                        : widget.state.menuFilter != 'Semua'
                        ? 'Lihat semua menu'
                        : null,
                    onAction: _query.isNotEmpty
                        ? () {
                            _search.clear();
                            setState(() => _query = '');
                          }
                        : widget.state.menuFilter != 'Semua'
                        ? () => widget.state.setMenuFilter('Semua')
                        : null,
                  )
                : RefreshIndicator(
                    color: KmColors.orange,
                    onRefresh: () async {
                      if (widget.state.hasBackend) {
                        await widget.state.refreshData();
                      }
                    },
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _MenuCard(
                        item: items[index],
                        onTap: widget.state.canManageRestaurant
                            ? () => widget.state.startMenuEdit(items[index].id)
                            : null,
                        canManage: widget.state.canManageRestaurant,
                        onAvailabilityChanged: () async {
                          try {
                            await widget.state.toggleMenuAvailability(
                              items[index].id,
                            );
                          } catch (error) {
                            if (context.mounted) {
                              showKmMessage(context, error.toString());
                            }
                          }
                        },
                        onArchive: () async {
                          try {
                            await widget.state.archiveMenu(items[index].id);
                          } catch (error) {
                            if (context.mounted) {
                              showKmMessage(context, error.toString());
                            }
                          }
                        },
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _addCategory() async {
    final name = await showKmTextInputDialog(
      context,
      title: 'Tambah kategori',
      labelText: 'Nama kategori',
      hintText: 'Contoh: Dessert',
      maxLength: 60,
    );
    if (name == null || name.isEmpty) return;
    try {
      await widget.state.addMenuCategory(name);
    } catch (error) {
      if (mounted) showKmMessage(context, error.toString());
    }
  }

  Future<void> _deleteCategory(String category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus kategori?'),
        content: Text('Kategori “$category” akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.state.deleteMenuCategory(category);
    } catch (error) {
      if (mounted) showKmMessage(context, error.toString());
    }
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({
    required this.item,
    required this.onTap,
    required this.onAvailabilityChanged,
    required this.onArchive,
    required this.canManage,
  });

  final MenuItem item;
  final VoidCallback? onTap;
  final VoidCallback onAvailabilityChanged;
  final VoidCallback onArchive;
  final bool canManage;

  @override
  Widget build(BuildContext context) => KmCard(
    onTap: canManage ? onTap : null,
    padding: const EdgeInsets.all(11),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: _menuImage(item.image, width: 68, height: 68),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                item.category,
                style: const TextStyle(color: KmColors.muted, fontSize: 11),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    formatRupiah(item.price),
                    style: const TextStyle(
                      color: KmColors.orangeDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  KmTag(
                    label: item.available ? 'Tersedia' : 'Habis',
                    background: item.available
                        ? const Color(0xFFEAF5EE)
                        : const Color(0xFFF3EFEA),
                    foreground: item.available ? KmColors.green : KmColors.muted,
                  ),
                ],
              ),
            ],
          ),
        ),
        if (canManage) ...[
          const SizedBox(width: 4),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                height: 30,
                child: Transform.scale(
                  scale: 0.78,
                  alignment: Alignment.centerRight,
                  child: Switch.adaptive(
                    value: item.available,
                    activeThumbColor: KmColors.orange,
                    onChanged: (_) => onAvailabilityChanged(),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 40,
                height: 40,
                child: PopupMenuButton<String>(
                  tooltip: 'Opsi menu',
                  onSelected: (value) {
                    if (value == 'archive') onArchive();
                  },
                  padding: EdgeInsets.zero,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(KmRadii.control),
                  ),
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'archive',
                      child: Row(
                        children: [
                          Icon(
                            Icons.archive_outlined,
                            size: 18,
                            color: KmColors.ink2,
                          ),
                          SizedBox(width: 8),
                          Text('Arsipkan'),
                        ],
                      ),
                    ),
                  ],
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    size: 19,
                    color: KmColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

class MenuFormScreen extends StatefulWidget {
  const MenuFormScreen({required this.state, super.key});

  final AppState state;

  @override
  State<MenuFormScreen> createState() => _MenuFormScreenState();
}

class _MenuFormScreenState extends State<MenuFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _description;
  String _category = 'Makanan';
  bool _available = true;
  String? _photoUrl;
  bool _busy = false;

  MenuItem? get _editing {
    final id = widget.state.editingMenuId;
    if (id == null) return null;
    for (final item in widget.state.menuItems) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    final item = _editing;
    _name = TextEditingController(text: item?.name ?? '');
    _price = TextEditingController(
      text: item == null ? '' : item.price.toString(),
    );
    _description = TextEditingController(text: item?.description ?? '');
    _category =
        item?.category ??
        (widget.state.menuCategories.contains('Makanan')
            ? 'Makanan'
            : widget.state.menuCategories.first);
    _available = item?.available ?? true;
    _photoUrl = item?.image.startsWith('http') == true ? item!.image : null;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
    state: widget.state,
    showNav: false,
    child: Column(
      children: [
        Expanded(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
              children: [
                PageHeading(
                  title: _editing == null ? 'Tambah Menu' : 'Edit Menu',
                  subtitle: _editing == null
                      ? 'Lengkapi detail menu baru'
                      : 'Ubah detail menu pilihan',
                  onBack: () => widget.state.navigate(AppScreen.menu),
                ),
                const SizedBox(height: 15),
                InkWell(
                  onTap: widget.state.canManageRestaurant ? _pickPhoto : null,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                        color: const Color(0xFFD8D1C8),
                        style: BorderStyle.solid,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: _photoUrl != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: Image.network(_photoUrl!, fit: BoxFit.cover),
                          )
                        : (_editing != null && _editing!.image.isNotEmpty)
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(15),
                            child: _menuImage(
                              _editing!.image,
                              width: double.infinity,
                              height: 120,
                            ),
                          )
                        : const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                color: KmColors.orange,
                                size: 28,
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Unggah foto menu',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'JPG/PNG · 1:1 · maks 2 MB',
                                style: TextStyle(
                                  color: KmColors.muted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 14),
                _formLabel('Nama menu'),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.restaurant_menu, size: 18),
                    hintText: 'Contoh: Nasi Goreng Kampung',
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'Nama menu wajib diisi'
                      : null,
                ),
                const SizedBox(height: 12),
                _formLabel('Kategori'),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  items: widget.state.menuCategories
                      .map(
                        (category) => DropdownMenuItem(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 12),
                _formLabel('Harga'),
                TextFormField(
                  controller: _price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    prefixText: 'Rp  ',
                    hintText: '28.000',
                  ),
                  validator: (value) {
                    final price = int.tryParse(
                      (value ?? '').replaceAll('.', '').trim(),
                    );
                    if (price == null || price <= 0) {
                      return 'Masukkan harga lebih dari 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                _formLabel('Deskripsi'),
                TextFormField(
                  controller: _description,
                  maxLines: 3,
                  maxLength: 160,
                  decoration: const InputDecoration(
                    hintText: 'Tulis bahan utama dan karakter rasa...',
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 4),
                KmCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _available,
                    activeThumbColor: KmColors.orange,
                    onChanged: (value) => setState(() => _available = value),
                    title: const Text(
                      'Tersedia untuk dipesan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: const Text(
                      'Menu langsung muncul di daftar pelanggan.',
                      style: TextStyle(fontSize: 11.5, color: KmColors.muted),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: KmColors.line)),
          ),
          child: SafeArea(
            top: false,
            child: KmPrimaryButton(
              label: _busy ? 'Menyimpan...' : 'Simpan Menu',
              onPressed: _busy ? null : _save,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _formLabel(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        color: KmColors.ink2,
        fontWeight: FontWeight.w600,
        fontSize: 12,
      ),
    ),
  );

  Future<void> _pickPhoto() async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      if (widget.state.hasBackend) {
        _photoUrl = await widget.state.uploadRestaurantImage(file, logo: false);
      } else {
        _photoUrl = null;
        showKmMessage(context, 'Unggah foto memerlukan koneksi restoran.');
      }
      if (mounted) setState(() {});
    } catch (error) {
      if (mounted) showKmMessage(context, error.toString());
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final isNewMenu = _editing == null;
    final parsedPrice = int.parse(_price.text.replaceAll('.', '').trim());
    setState(() => _busy = true);
    try {
      await widget.state.saveMenu(
        name: _name.text.trim(),
        category: _category,
        price: parsedPrice,
        description: _description.text.trim(),
        available: _available,
        photoUrl: _photoUrl,
      );
      if (mounted) {
        showKmMessage(
          context,
          isNewMenu
              ? 'Menu baru berhasil ditambahkan.'
              : 'Menu berhasil diperbarui.',
        );
      }
    } catch (error) {
      if (mounted) showKmMessage(context, error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

Widget _menuImage(
  String image, {
  required double width,
  required double height,
}) {
  if (image.isEmpty) {
    return Container(
      width: width,
      height: height,
      color: KmColors.soft,
      child: const Icon(Icons.restaurant_menu, color: KmColors.orange),
    );
  }
  return image.startsWith('http')
      ? Image.network(image, width: width, height: height, fit: BoxFit.cover)
      : Image.asset(image, width: width, height: height, fit: BoxFit.cover);
}
