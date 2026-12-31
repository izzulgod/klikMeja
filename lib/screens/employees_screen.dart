import 'package:flutter/material.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class EmployeesScreen extends StatelessWidget {
  const EmployeesScreen({required this.state, super.key});

  final AppState state;

  int _roleRank(String role) => switch (role) {
    'owner' => 0,
    'manager' => 1,
    'cashier' => 2,
    'waiter' => 3,
    'kitchen' => 4,
    _ => 5,
  };

  @override
  Widget build(BuildContext context) {
    final sorted = [...state.employees]
      ..sort((a, b) {
        final roleDiff = _roleRank(a.role).compareTo(_roleRank(b.role));
        if (roleDiff != 0) return roleDiff;
        return a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    final memberCount = sorted.where((e) => !e.invitationPending).length;
    final pendingCount = sorted.where((e) => e.invitationPending).length;
    final subtitle = pendingCount > 0
        ? '$memberCount anggota · $pendingCount pending'
        : '$memberCount anggota';

    return AppScaffold(
      state: state,
      showNav: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          PageHeading(
            title: 'Kelola Karyawan',
            subtitle: subtitle,
            onBack: () => state.navigate(AppScreen.profile),
            trailing: FilledButton.icon(
              onPressed: () => state.startEmployeeEdit(null),
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text(
                'Tambah',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: KmColors.orange,
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(KmRadii.control),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (sorted.isEmpty)
            EmptyState(
              title: 'Belum ada karyawan',
              description:
                  'Tambahkan akun kasir, pelayan, atau dapur agar tim bisa mengelola pesanan.',
              icon: Icons.people_outline_rounded,
              actionLabel: 'Tambah karyawan',
              onAction: () => state.startEmployeeEdit(null),
            )
          else
            KmCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: List.generate(sorted.length, (index) {
                final employee = sorted[index];
                final originalIndex = state.employees.indexOf(employee);
                return Column(
                  children: [
                    _EmployeeRow(
                      employee: employee,
                      canEdit:
                          employee.role != 'owner' &&
                          (employee.role != 'manager' ||
                              state.currentMembershipRole == 'owner'),
                      onTap: () => state.startEmployeeEdit(employee),
                      onChanged: () async {
                        try {
                          await state.toggleEmployee(originalIndex);
                        } catch (error) {
                          if (context.mounted) {
                            showKmMessage(context, error.toString());
                          }
                        }
                      },
                      onRemove: () async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                            title: Text(
                              employee.invitationPending
                                  ? 'Batalkan undangan?'
                                  : 'Hapus akses karyawan?',
                              style: kmTitleStyle(size: 17),
                            ),
                            content: Text(
                              employee.invitationPending
                                  ? 'Undangan untuk ${employee.name} (${employee.email}) akan dibatalkan.'
                                  : '${employee.name} tidak akan bisa mengakses restoran ini lagi.',
                              style: const TextStyle(
                                color: KmColors.ink2,
                                fontSize: 12.5,
                                height: 1.45,
                              ),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, false),
                                child: const Text('Batal'),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, true),
                                style: FilledButton.styleFrom(
                                  backgroundColor: KmColors.red,
                                ),
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true) return;
                        try {
                          await state.removeEmployee(employee);
                          if (context.mounted) {
                            showKmMessage(
                              context,
                              employee.invitationPending
                                  ? 'Undangan dibatalkan.'
                                  : 'Akses karyawan dihapus.',
                            );
                          }
                        } catch (error) {
                          if (context.mounted) {
                            showKmMessage(context, error.toString());
                          }
                        }
                      },
                    ),
                    if (index < sorted.length - 1)
                      const Divider(
                        height: 1,
                        indent: 64,
                        color: KmColors.line,
                      ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmployeeRow extends StatelessWidget {
  const _EmployeeRow({
    required this.employee,
    required this.canEdit,
    required this.onChanged,
    required this.onTap,
    required this.onRemove,
  });

  final RestaurantEmployee employee;
  final bool canEdit;
  final VoidCallback onChanged;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final avatar = switch (employee.initials) {
      'DA' => const Color(0xFFF06A0C),
      'SW' => const Color(0xFFEAF5EE),
      'RM' => const Color(0xFFEEF3F8),
      'NP' => const Color(0xFFFBF1E2),
      _ => KmColors.wash,
    };
    final textColor = employee.initials == 'DA'
        ? Colors.white
        : employee.initials == 'SW'
        ? const Color(0xFF166534)
        : employee.initials == 'RM'
        ? KmColors.blue
        : employee.initials == 'NP'
        ? const Color(0xFF92400E)
        : KmColors.ink2;
    return InkWell(
      onTap: employee.invitationPending || !canEdit ? null : onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            CircleAvatar(
              radius: 21,
              backgroundColor: avatar,
              child: Text(
                employee.initials,
                style: TextStyle(
                  color: textColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          employee.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      KmTag(
                        label: employee.invitationPending
                            ? 'Undangan'
                            : !employee.active
                            ? 'Nonaktif'
                            : employee.job.isNotEmpty
                            ? employee.job
                            : employee.role,
                        background: employee.invitationPending
                            ? const Color(0xFFFBF1E2)
                            : !employee.active
                            ? const Color(0xFFF3EFEA)
                            : employee.role == 'owner'
                            ? KmColors.ink.withValues(alpha: 0.08)
                            : KmColors.soft,
                        foreground: employee.invitationPending
                            ? KmColors.amber
                            : !employee.active
                            ? KmColors.muted
                            : employee.role == 'owner'
                            ? KmColors.ink
                            : KmColors.orangeDark,
                      ),
                    ],
                  ),
                  if (employee.shift.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      employee.shift,
                      style: const TextStyle(
                        color: KmColors.ink2,
                        fontSize: 11,
                      ),
                    ),
                  ],
                  const SizedBox(height: 1),
                  Text(
                    employee.email.isEmpty ? 'Anggota aktif' : employee.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: KmColors.muted, fontSize: 11),
                  ),
                ],
              ),
            ),
            if (employee.role != 'owner' && canEdit)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!employee.invitationPending)
                    Transform.scale(
                      scale: 0.78,
                      child: Switch.adaptive(
                        value: employee.active,
                        activeThumbColor: KmColors.orange,
                        onChanged: (_) => onChanged(),
                      ),
                    ),
                  SizedBox(
                    width: 40,
                    height: 44,
                    child: PopupMenuButton<String>(
                      tooltip: 'Opsi karyawan',
                      onSelected: (value) {
                        if (value == 'remove') onRemove();
                      },
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(KmRadii.control),
                      ),
                      icon: const Icon(
                        Icons.more_vert_rounded,
                        size: 20,
                        color: KmColors.muted,
                      ),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'remove',
                          child: Row(
                            children: [
                              const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: KmColors.red,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                employee.invitationPending
                                    ? 'Batalkan undangan'
                                    : 'Hapus akses',
                                style: const TextStyle(
                                  color: KmColors.red,
                                  fontWeight: FontWeight.w600,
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
          ],
        ),
      ),
    );
  }
}

class EmployeeFormScreen extends StatefulWidget {
  const EmployeeFormScreen({required this.state, super.key});

  final AppState state;

  @override
  State<EmployeeFormScreen> createState() => _EmployeeFormScreenState();
}

class _EmployeeFormScreenState extends State<EmployeeFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _phone = TextEditingController();
  bool _obscurePassword = true;
  String _job = 'Kasir';
  String _shift = 'Shift Pagi';
  String _role = 'cashier';
  bool _busy = false;

  RestaurantEmployee? get _editing => widget.state.editingEmployee;

  @override
  void initState() {
    super.initState();
    final employee = _editing;
    _name.text = employee?.name ?? '';
    _email.text = employee?.email ?? '';
    _phone.text = employee?.phone ?? '';
    _job = employee?.job ?? 'Kasir';
    _shift = employee?.shift.isNotEmpty == true
        ? employee!.shift
        : 'Shift Pagi';
    _role = employee?.role ?? 'cashier';
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _phone.dispose();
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              children: [
                PageHeading(
                  title: _editing == null ? 'Tambah Karyawan' : 'Edit Karyawan',
                  subtitle: _editing == null
                      ? 'Buat akun anggota tim baru'
                      : 'Ubah akses dan detail anggota',
                  onBack: () => widget.state.navigate(AppScreen.employees),
                ),
                const SizedBox(height: 18),
                _label('Nama lengkap'),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.person_outline, size: 18),
                    hintText: 'Nama lengkap karyawan',
                  ),
                  validator: (value) => (value?.trim().isEmpty ?? true)
                      ? 'Nama lengkap wajib diisi'
                      : null,
                ),
                const SizedBox(height: 13),
                _label('Email'),
                TextFormField(
                  controller: _email,
                  readOnly: _editing != null,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.mail_outline, size: 18),
                    hintText: 'email@restoran.com',
                  ),
                  validator: (value) {
                    final email = value?.trim() ?? '';
                    return email.contains('@') && email.contains('.')
                        ? null
                        : 'Masukkan email yang valid';
                  },
                ),
                if (_editing == null) ...[
                  const SizedBox(height: 13),
                  _label('Kata sandi awal'),
                  TextFormField(
                    controller: _password,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.lock_outline, size: 18),
                      hintText: 'Minimal 8 karakter',
                      suffixIcon: IconButton(
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          size: 19,
                        ),
                      ),
                    ),
                    validator: (value) {
                      if (!widget.state.hasBackend) return null;
                      return (value?.length ?? 0) < 8
                          ? 'Kata sandi minimal 8 karakter'
                          : null;
                    },
                  ),
                ],
                const SizedBox(height: 13),
                _label('Nomor telepon'),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.phone_outlined, size: 18),
                    hintText: '08xxxxxxxxxx',
                  ),
                  validator: (value) => (value?.trim().length ?? 0) < 9
                      ? 'Masukkan nomor telepon yang valid'
                      : null,
                ),
                const SizedBox(height: 13),
                _label('Jabatan'),
                DropdownButtonFormField<String>(
                  initialValue: _job,
                  items:
                      <String>{'Manager', 'Kasir', 'Waitress', 'Kitchen', _job}
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                  onChanged: (value) => setState(() => _job = value!),
                ),
                const SizedBox(height: 13),
                _label('Peran akses'),
                DropdownButtonFormField<String>(
                  initialValue: _role,
                  items: const [
                    DropdownMenuItem(value: 'manager', child: Text('Manager')),
                    DropdownMenuItem(value: 'cashier', child: Text('Kasir')),
                    DropdownMenuItem(value: 'waiter', child: Text('Waiter')),
                    DropdownMenuItem(value: 'kitchen', child: Text('Kitchen')),
                  ],
                  onChanged: (value) => setState(() => _role = value!),
                ),
                const SizedBox(height: 13),
                _label('Shift'),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Shift Pagi', label: Text('Pagi')),
                    ButtonSegment(value: 'Shift Siang', label: Text('Siang')),
                    ButtonSegment(value: 'Shift Sore', label: Text('Sore')),
                  ],
                  selected: {_shift},
                  onSelectionChanged: (value) =>
                      setState(() => _shift = value.first),
                  style: ButtonStyle(
                    textStyle: const WidgetStatePropertyAll(
                      TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                KmCard(
                  color: KmColors.soft.withValues(alpha: 0.55),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        color: KmColors.orangeDark,
                        size: 17,
                      ),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'Akun karyawan langsung aktif tanpa perlu verifikasi email. Bagikan email & kata sandi awal kepada karyawan agar dapat langsung masuk.',
                          style: TextStyle(
                            color: KmColors.ink2,
                            fontSize: 11.5,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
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
              label: _busy
                  ? 'Menyimpan...'
                  : _editing == null
                  ? 'Daftarkan Karyawan'
                  : 'Simpan Perubahan',
              onPressed: _busy ? null : _save,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _label(String text) => Padding(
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

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _busy = true);
    try {
      if (_editing == null) {
        await widget.state.addEmployee(
          name: _name.text.trim(),
          job: _job,
          shift: _shift,
          email: _email.text.trim(),
          phone: _phone.text.trim(),
          role: _role,
          password: _password.text,
        );
      } else {
        await widget.state.updateEmployee(
          _editing!,
          name: _name.text.trim(),
          phone: _phone.text.trim(),
          job: _job,
          shift: _shift,
          role: _role,
        );
        widget.state.navigate(AppScreen.employees);
      }
      if (mounted) {
        showKmMessage(
          context,
          _editing == null
              ? 'Akun karyawan dibuat. Bagikan email & kata sandi untuk login.'
              : 'Detail karyawan diperbarui.',
        );
      }
    } catch (error) {
      if (mounted) {
        showKmMessage(
          context,
          error.toString().replaceFirst('Bad state: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
