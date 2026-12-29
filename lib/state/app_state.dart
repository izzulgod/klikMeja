import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

class AppState extends ChangeNotifier {
  AppState({this.supabaseClient})
    : restoringSession = supabaseClient?.auth.currentUser != null;

  final SupabaseClient? supabaseClient;

  AppScreen screen = AppScreen.login;
  bool restoringSession = false;
  UserRole role = UserRole.owner;
  String? currentUserName;
  String? currentUserEmail;
  String? currentUserAvatar;
  Uint8List? currentUserAvatarBytes;
  String? currentRestaurantId;
  String? currentRestaurantName;
  String? currentRestaurantSlug;
  String? currentRestaurantPhone;
  String? currentRestaurantAddress;
  String? currentRestaurantLogo;
  String currentMembershipRole = 'owner';
  RealtimeChannel? _ordersChannel;
  bool loadingData = false;
  bool isSeedingDemoData = false;
  bool demoDataPromptDismissed = false;
  String? dataError;
  int reportSales = 0;
  int reportOrderCount = 0;
  List<Map<String, dynamic>> reportTopItems = [];
  bool reportLoading = false;
  bool reportLoaded = false;
  int _reportRequestId = 0;
  String? reportError;
  String selectedOrderId = 'A-014';
  String? editingMenuId;
  String? editingEmployeeId;
  String aiPrompt = '';
  String? aiAnswer;
  String? aiError;
  bool aiLoading = false;
  final List<AiChatSession> aiSessions = [];
  String? aiActiveSessionId;
  List<AiConversation> get aiConversations => [
    for (final session in aiSessions) ...session.turns,
  ];
  AiChatSession? get activeAiSession => aiSessions.isEmpty
      ? null
      : aiSessions.firstWhere(
          (session) => session.id == aiActiveSessionId,
          orElse: () => aiSessions.first,
        );
  String aiCurrentModel = 'openrouter/free';
  int? aiUsageUsed;
  int? aiUsageLimit;
  int? aiUsageRemaining;
  bool aiStatusLoading = false;
  String? aiStatusError;
  String? aiHistoryError;
  String? _aiHistoryKey;
  int _aiRequestId = 0;
  int _aiSessionSeq = 0;
  String menuFilter = 'Semua';
  final List<String> menuCategories = ['Makanan', 'Minuman', 'Camilan'];
  String orderTab = 'Aktif';
  String orderFilter = 'Semua';
  String reportPeriod = 'Bulan ini';
  String reviewFilter = 'Semua';
  String? startupError;
  String? verificationEmail;

  bool get hasBackend => supabaseClient != null;
  bool get canManageRestaurant =>
      !hasBackend ||
      currentMembershipRole == 'owner' ||
      currentMembershipRole == 'manager';
  bool get canOfferDemoData =>
      hasBackend &&
      role == UserRole.owner &&
      currentMembershipRole == 'owner' &&
      currentRestaurantId != null &&
      !loadingData &&
      !demoDataPromptDismissed &&
      dataError == null &&
      menuItems.isEmpty &&
      restaurantTables.isEmpty &&
      orders.isEmpty;

  Future<void> restoreSession() async {
    final user = supabaseClient?.auth.currentUser;
    if (user == null) {
      if (restoringSession) {
        restoringSession = false;
        notifyListeners();
      }
      return;
    }
    try {
      await _openWorkspaceFor(user);
    } on PostgrestException catch (error) {
      startupError = 'Gagal memuat akun restoran: ${error.message}';
    } finally {
      restoringSession = false;
      notifyListeners();
    }
  }

  final List<RestaurantOrder> orders = [
    const RestaurantOrder(
      id: 'A-014',
      table: 'Meja 04',
      customer: 'Nadia Putri',
      time: '19.42',
      total: 44000,
      payment: 'Tunai',
      status: OrderStatus.awaitingPayment,
      lines: [
        OrderLine(
          name: 'Nasi Goreng Kampung',
          quantity: 1,
          price: 28000,
          image: 'assets/images/nasi-goreng.jpg',
        ),
        OrderLine(
          name: 'Es Teh Manis',
          quantity: 2,
          price: 8000,
          image: 'assets/images/es-teh.jpg',
        ),
      ],
    ),
    const RestaurantOrder(
      id: 'A-013',
      table: 'Meja 02',
      customer: 'Rizky Pratama',
      time: '19.36',
      total: 58000,
      payment: 'QRIS',
      status: OrderStatus.processing,
      lines: [
        OrderLine(
          name: 'Ayam Bakar Madu',
          quantity: 1,
          price: 36000,
          image: 'assets/images/ayam-bakar.jpg',
        ),
        OrderLine(
          name: 'Es Teh Manis',
          quantity: 2,
          price: 8000,
          image: 'assets/images/es-teh.jpg',
        ),
      ],
    ),
    const RestaurantOrder(
      id: 'A-012',
      table: 'Meja 07',
      customer: 'Dewi Anggraini',
      time: '19.21',
      total: 36000,
      payment: 'Tunai',
      status: OrderStatus.ready,
      lines: [
        OrderLine(
          name: 'Soto Ayam Lamongan',
          quantity: 1,
          price: 30000,
          image: 'assets/images/soto-ayam.jpg',
        ),
        OrderLine(
          name: 'Es Teh Manis',
          quantity: 1,
          price: 6000,
          image: 'assets/images/es-teh.jpg',
        ),
      ],
    ),
    const RestaurantOrder(
      id: 'A-011',
      table: 'Meja 01',
      customer: 'Bima Saputra',
      time: '19.05',
      total: 52000,
      payment: 'QRIS',
      status: OrderStatus.delivered,
      lines: [
        OrderLine(
          name: 'Ayam Bakar Madu',
          quantity: 1,
          price: 36000,
          image: 'assets/images/ayam-bakar.jpg',
        ),
        OrderLine(
          name: 'Kopi Susu Gula Aren',
          quantity: 1,
          price: 16000,
          image: 'assets/images/kopi-susu.jpg',
        ),
      ],
    ),
    const RestaurantOrder(
      id: 'A-010',
      table: 'Meja 05',
      customer: 'Andi Wijaya',
      time: '18.52',
      total: 34000,
      payment: 'Tunai',
      status: OrderStatus.delivered,
      lines: [
        OrderLine(
          name: 'Pisang Goreng Keju',
          quantity: 1,
          price: 22000,
          image: 'assets/images/pisang-goreng.jpg',
        ),
        OrderLine(
          name: 'Es Teh Manis',
          quantity: 2,
          price: 6000,
          image: 'assets/images/es-teh.jpg',
        ),
      ],
    ),
  ];

  final List<MenuItem> menuItems = [
    const MenuItem(
      id: 'M-01',
      name: 'Nasi Goreng Kampung',
      category: 'Makanan',
      price: 28000,
      description: 'Nasi goreng dengan telur, ayam, dan sambal khas.',
      image: 'assets/images/nasi-goreng.jpg',
    ),
    const MenuItem(
      id: 'M-02',
      name: 'Ayam Bakar Madu',
      category: 'Makanan',
      price: 36000,
      description: 'Ayam bakar empuk dengan olesan madu.',
      image: 'assets/images/ayam-bakar.jpg',
    ),
    const MenuItem(
      id: 'M-03',
      name: 'Soto Ayam Lamongan',
      category: 'Makanan',
      price: 30000,
      description: 'Soto ayam hangat dengan koya gurih.',
      image: 'assets/images/soto-ayam.jpg',
    ),
    const MenuItem(
      id: 'M-04',
      name: 'Es Teh Manis',
      category: 'Minuman',
      price: 6000,
      description: 'Teh pilihan disajikan dingin.',
      image: 'assets/images/es-teh.jpg',
    ),
    const MenuItem(
      id: 'M-05',
      name: 'Kopi Susu Gula Aren',
      category: 'Minuman',
      price: 16000,
      description: 'Kopi susu dengan gula aren asli.',
      image: 'assets/images/kopi-susu.jpg',
    ),
    const MenuItem(
      id: 'M-06',
      name: 'Pisang Goreng Keju',
      category: 'Camilan',
      price: 22000,
      description: 'Pisang goreng renyah dengan keju parut.',
      image: 'assets/images/pisang-goreng.jpg',
    ),
  ];

  final List<RestaurantEmployee> employees = [
    const RestaurantEmployee(
      name: 'Dimas Aryo',
      job: 'Kasir',
      shift: 'Shift Sore',
      email: 'dimas@klikmeja.id',
      initials: 'DA',
    ),
    const RestaurantEmployee(
      name: 'Sari Wulandari',
      job: 'Waitress',
      shift: 'Shift Siang',
      email: 'sari@klikmeja.id',
      initials: 'SW',
    ),
    const RestaurantEmployee(
      name: 'Raka Mahendra',
      job: 'Kitchen',
      shift: 'Shift Sore',
      email: 'raka@klikmeja.id',
      initials: 'RM',
    ),
    const RestaurantEmployee(
      name: 'Nadia Putri',
      job: 'Kasir',
      shift: 'Shift Pagi',
      email: 'nadia@klikmeja.id',
      initials: 'NP',
    ),
    const RestaurantEmployee(
      name: 'Yoga Saputra',
      job: 'Waitress',
      shift: 'Shift Sore',
      email: 'yoga@klikmeja.id',
      initials: 'YS',
      active: false,
    ),
  ];
  final List<RestaurantTable> restaurantTables = [];

  RestaurantOrder get selectedOrder =>
      orders.firstWhere((order) => order.id == selectedOrderId);

  bool _isActiveOrder(RestaurantOrder order) =>
      order.status != OrderStatus.delivered &&
      order.status != OrderStatus.cancelled;

  int get activeOrdersCount => orders.where(_isActiveOrder).length;
  int get completedOrdersCount =>
      orders.where((order) => !_isActiveOrder(order)).length;

  List<RestaurantOrder> get filteredOrders => orders.where((order) {
    final active = _isActiveOrder(order);
    if (orderTab == 'Aktif' && !active) return false;
    if (orderTab == 'Selesai' && active) return false;
    if (orderFilter == 'Semua') return true;
    return switch (orderFilter) {
      'Bayar' => order.status == OrderStatus.awaitingPayment,
      'Antrean' => order.status == OrderStatus.waitingQueue,
      'Diproses' => order.status == OrderStatus.processing,
      'Siap' => order.status == OrderStatus.ready,
      'Selesai' => order.status == OrderStatus.delivered,
      'Dibatalkan' => order.status == OrderStatus.cancelled,
      _ => order.status.label == orderFilter,
    };
  }).toList();

  List<MenuItem> get filteredMenu => menuItems.where((item) {
    return menuFilter == 'Semua' || item.category == menuFilter;
  }).toList();

  void chooseRole(UserRole nextRole) {
    role = nextRole;
    notifyListeners();
  }

  Future<void> signIn({String email = '', String password = ''}) async {
    final client = supabaseClient;
    if (client == null) {
      screen = AppScreen.home;
      notifyListeners();
      return;
    }

    final response = await client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    final user = response.user;
    if (user == null) {
      throw const AuthException('Login berhasil tanpa informasi akun.');
    }
    await _openWorkspaceFor(user);
  }

  Future<bool> signUpOwner({
    required String name,
    required String email,
    required String password,
  }) async {
    final client = supabaseClient;
    if (client == null) {
      throw StateError('Supabase belum dikonfigurasi untuk aplikasi ini.');
    }

    final response = await client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': name.trim()},
      emailRedirectTo: kIsWeb ? Uri.base.origin : null,
    );
    currentUserName = name.trim();
    final user = response.user;
    if (user == null) {
      throw const AuthException(
        'Pendaftaran tidak mengembalikan informasi akun.',
      );
    }
    currentUserEmail = user.email;
    if (response.session == null) {
      verificationEmail = user.email ?? email.trim();
      screen = AppScreen.emailVerification;
      notifyListeners();
      return false;
    }

    await _openWorkspaceFor(user);
    return true;
  }

  Future<void> resetPassword(String email) async {
    final cleanEmail = email.trim();
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      throw StateError('Masukkan alamat email yang valid.');
    }
    if (!hasBackend) return;
    await supabaseClient!.auth.resetPasswordForEmail(
      cleanEmail,
      redirectTo: kIsWeb ? Uri.base.origin : null,
    );
  }

  Future<void> resendSignupConfirmation() async {
    final email = verificationEmail;
    if (supabaseClient == null || email == null) {
      throw StateError('Email verifikasi tidak tersedia.');
    }
    await supabaseClient!.auth.resend(
      type: OtpType.signup,
      email: email,
      emailRedirectTo: kIsWeb ? Uri.base.origin : null,
    );
  }

  Future<void> createRestaurant({
    required String name,
    String phone = '',
    String address = '',
  }) async {
    final client = supabaseClient;
    if (client == null) {
      throw StateError('Supabase belum dikonfigurasi untuk aplikasi ini.');
    }

    final restaurantId = await client.rpc(
      'create_restaurant_for_current_user',
      params: {
        'p_name': name.trim(),
        'p_phone': phone.trim().isEmpty ? null : phone.trim(),
        'p_address': address.trim().isEmpty ? null : address.trim(),
      },
    );
    currentRestaurantId = restaurantId.toString();
    currentRestaurantName = name.trim();
    currentUserEmail = client.auth.currentUser?.email;
    role = UserRole.owner;
    currentMembershipRole = 'owner';
    final restaurant = await client
        .from('restaurants')
        .select('slug,phone,address,logo_url,demo_seeded_at')
        .eq('id', currentRestaurantId!)
        .single();
    currentRestaurantSlug = restaurant['slug'] as String?;
    currentRestaurantPhone = restaurant['phone'] as String?;
    currentRestaurantAddress = restaurant['address'] as String?;
    currentRestaurantLogo = restaurant['logo_url'] as String?;
    demoDataPromptDismissed = restaurant['demo_seeded_at'] != null;
    final userId = client.auth.currentUser?.id;
    if (userId != null) await _loadAiHistory(userId, currentRestaurantId!);
    await _loadRestaurantData();
    _subscribeToOrders();
    screen = AppScreen.home;
    notifyListeners();
  }

  Future<void> _openWorkspaceFor(User user) async {
    final client = supabaseClient!;
    demoDataPromptDismissed = false;
    aiSessions.clear();
    aiActiveSessionId = null;
    _aiHistoryKey = null;
    await client.rpc('accept_restaurant_invitations');
    final membership = await client
        .from('restaurant_members')
        .select('restaurant_id, role, restaurants(name,demo_seeded_at)')
        .eq('user_id', user.id)
        .eq('active', true)
        .order('created_at')
        .limit(1)
        .maybeSingle();

    currentUserEmail = user.email;
    final fullName = user.userMetadata?['full_name'];
    currentUserName = fullName is String && fullName.trim().isNotEmpty
        ? fullName.trim()
        : null;
    final avatarMeta = user.userMetadata?['avatar_url'];
    currentUserAvatar = avatarMeta is String && avatarMeta.trim().isNotEmpty
        ? avatarMeta.trim()
        : null;
    unawaited(_loadLocalAvatar());
    if (membership == null) {
      final inactiveMembership = await client
          .from('restaurant_members')
          .select('active')
          .eq('user_id', user.id)
          .limit(1)
          .maybeSingle();
      if (inactiveMembership != null && inactiveMembership['active'] == false) {
        startupError = 'Akses ke restoran ini telah dinonaktifkan. Hubungi pemilik restoran.';
        screen = AppScreen.login;
        notifyListeners();
        return;
      }
    }
    currentRestaurantId = membership?['restaurant_id'] as String?;
    currentMembershipRole = membership?['role'] as String? ?? 'owner';
    final restaurant = membership?['restaurants'];
    currentRestaurantName = restaurant is Map<String, dynamic>
        ? restaurant['name'] as String?
        : null;
    demoDataPromptDismissed =
        restaurant is Map<String, dynamic> &&
        restaurant['demo_seeded_at'] != null;
    role =
        currentMembershipRole == 'owner' || currentMembershipRole == 'manager'
        ? UserRole.owner
        : UserRole.staff;
    if (membership == null) {
      if (hasBackend) {
        orders.clear();
        menuItems.clear();
        employees.clear();
        restaurantTables.clear();
        menuCategories
          ..clear()
          ..addAll(['Makanan', 'Minuman', 'Camilan']);
      }
      currentRestaurantName = null;
      currentRestaurantPhone = null;
      currentRestaurantAddress = null;
      currentRestaurantLogo = null;
      currentRestaurantSlug = null;
      screen = AppScreen.restaurantSetup;
    } else {
      final restaurantId = currentRestaurantId!;
      await _loadAiHistory(user.id, restaurantId);
      final restaurantRow = await client
          .from('restaurants')
          .select('name,slug,phone,address,logo_url,demo_seeded_at')
          .eq('id', restaurantId)
          .single();
      currentRestaurantName = restaurantRow['name'] as String?;
      currentRestaurantSlug = restaurantRow['slug'] as String?;
      currentRestaurantPhone = restaurantRow['phone'] as String?;
      currentRestaurantAddress = restaurantRow['address'] as String?;
      currentRestaurantLogo = restaurantRow['logo_url'] as String?;
      demoDataPromptDismissed = restaurantRow['demo_seeded_at'] != null;
      orders.clear();
      menuItems.clear();
      employees.clear();
      restaurantTables.clear();
      await _loadRestaurantData();
      _subscribeToOrders();
      screen = AppScreen.home;
      if (canManageRestaurant) {
        unawaited(loadReport());
      }
    }
    notifyListeners();
  }

  Future<void> _loadRestaurantData() async {
    final client = supabaseClient!;
    final restaurantId = currentRestaurantId!;
    loadingData = true;
    notifyListeners();
    late final List<dynamic> results;
    try {
      results = await Future.wait([
        client
            .from('menu_items')
            .select('id,name,category,price,description,photo_url,available')
            .eq('restaurant_id', restaurantId)
            .isFilter('archived_at', null)
            .order('created_at'),
        client
            .from('restaurant_members')
            .select(
              'id,user_id,role,active,employee_details(full_name,email,phone,job_title,shift)',
            )
            .eq('restaurant_id', restaurantId)
            .order('created_at'),
        client
            .from('restaurant_tables')
            .select('id,name,qr_token,active')
            .eq('restaurant_id', restaurantId)
            .order('created_at'),
        client
            .from('restaurant_orders')
            .select(
              'id,order_number,customer_name,payment_method,status,total,created_at,restaurant_tables(name),restaurant_order_lines(item_name,quantity,unit_price,menu_items(photo_url))',
            )
            .eq('restaurant_id', restaurantId)
            .order('created_at', ascending: false),
        client
            .from('restaurant_invitations')
            .select('id,email,full_name,phone,role,job_title,shift')
            .eq('restaurant_id', restaurantId)
            .isFilter('accepted_at', null)
            .isFilter('revoked_at', null),
        client
            .from('restaurant_menu_categories')
            .select('name')
            .eq('restaurant_id', restaurantId)
            .order('name'),
      ]);
    } catch (error) {
      loadingData = false;
      dataError = error.toString();
      notifyListeners();
      rethrow;
    }
    menuItems
      ..clear()
      ..addAll(
        (results[0] as List).map(
          (row) => MenuItem(
            id: row['id'].toString(),
            name: row['name'] as String,
            category: row['category'] as String? ?? 'Makanan',
            price: (row['price'] as num).toInt(),
            description: row['description'] as String? ?? '',
            image: row['photo_url'] as String? ?? '',
            available: row['available'] as bool? ?? true,
          ),
        ),
      );
    final loadedCategories = <String>{
      'Makanan',
      'Minuman',
      'Camilan',
      ...(results[5] as List).map((row) => row['name'] as String),
      ...menuItems.map((item) => item.category),
    }.toList()..sort();
    menuCategories
      ..clear()
      ..addAll(loadedCategories);
    employees
      ..clear()
      ..addAll(
        (results[1] as List).map((row) {
          final detail = row['employee_details'] as Map<String, dynamic>? ?? {};
          final name =
              (detail['full_name'] as String?)?.trim().isNotEmpty == true
              ? detail['full_name'] as String
              : row['user_id'] == supabaseClient?.auth.currentUser?.id
              ? currentUserName ?? ''
              : '';
          final role = row['role'] as String;
          final savedJob = (detail['job_title'] as String?)?.trim();
          final job = savedJob?.isNotEmpty == true
              ? savedJob!
              : switch (role) {
                  'owner' => 'Pemilik',
                  'manager' => 'Manager',
                  'cashier' => 'Kasir',
                  'kitchen' => 'Kitchen',
                  'waiter' => 'Waitress',
                  _ => 'Karyawan',
                };
          return RestaurantEmployee(
            id: row['id'] as String,
            name: name.isEmpty ? 'Anggota restoran' : name,
            job: job,
            shift: detail['shift'] as String? ?? '',
            email:
                detail['email'] as String? ??
                (row['user_id'] == supabaseClient?.auth.currentUser?.id
                    ? currentUserEmail ?? ''
                    : ''),
            initials: _initials(name),
            phone: detail['phone'] as String? ?? '',
            active: row['active'] as bool? ?? false,
            role: row['role'] as String,
          );
        }),
      );
    employees.addAll(
      (results[4] as List).map((raw) {
        final row = raw as Map<String, dynamic>;
        return RestaurantEmployee(
          id: row['id'] as String,
          name: row['full_name'] as String? ?? '',
          job: row['job_title'] as String? ?? row['role'] as String,
          shift: row['shift'] as String? ?? '',
          email: row['email'] as String,
          initials: _initials(row['full_name'] as String? ?? ''),
          phone: row['phone'] as String? ?? '',
          role: row['role'] as String,
          invitationPending: true,
        );
      }),
    );
    restaurantTables
      ..clear()
      ..addAll(
        (results[2] as List).map(
          (row) => RestaurantTable(
            id: row['id'] as String,
            name: row['name'] as String,
            qrToken: row['qr_token'] as String,
            active: row['active'] as bool? ?? true,
          ),
        ),
      );
    orders
      ..clear()
      ..addAll((results[3] as List).map(_orderFromRow));
    if (orders.isNotEmpty) selectedOrderId = orders.first.id;
    loadingData = false;
    dataError = null;
    notifyListeners();
  }

  RestaurantOrder _orderFromRow(dynamic raw) {
    final row = raw as Map<String, dynamic>;
    final createdAt = DateTime.tryParse(row['created_at'] as String? ?? '');
    final table = row['restaurant_tables'] as Map<String, dynamic>?;
    final status = switch (row['status'] as String?) {
      'waiting_queue' => OrderStatus.waitingQueue,
      'processing' => OrderStatus.processing,
      'ready' => OrderStatus.ready,
      'delivered' => OrderStatus.delivered,
      'cancelled' => OrderStatus.cancelled,
      _ => OrderStatus.awaitingPayment,
    };
    final lines = (row['restaurant_order_lines'] as List? ?? []).map((rawLine) {
      final line = rawLine as Map<String, dynamic>;
      return OrderLine(
        name: line['item_name'] as String,
        quantity: (line['quantity'] as num).toInt(),
        price: (line['unit_price'] as num).toInt(),
        image:
            (line['menu_items'] as Map<String, dynamic>?)?['photo_url']
                as String? ??
            _sampleMenuImage(line['item_name'] as String),
      );
    }).toList();
    return RestaurantOrder(
      id: row['id'] as String,
      table: table?['name'] as String? ?? 'Tanpa meja',
      customer: row['customer_name'] as String? ?? 'Pelanggan',
      time: createdAt == null
          ? ''
          : '${createdAt.toLocal().hour.toString().padLeft(2, '0')}:${createdAt.toLocal().minute.toString().padLeft(2, '0')}',
      total: (row['total'] as num).toInt(),
      payment: row['payment_method'] as String? ?? 'Tunai',
      status: status,
      lines: lines,
      createdAt: createdAt,
      displayNumber: row['order_number']?.toString(),
    );
  }

  String _initials(String name) => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .take(2)
      .map((part) => part[0].toUpperCase())
      .join();

  String _sampleMenuImage(String name) => switch (name) {
    'Nasi Goreng Kampung' => 'assets/images/nasi-goreng.jpg',
    'Ayam Bakar Madu' => 'assets/images/ayam-bakar.jpg',
    'Soto Ayam Lamongan' => 'assets/images/soto-ayam.jpg',
    'Es Teh Manis' => 'assets/images/es-teh.jpg',
    'Kopi Susu Gula Aren' => 'assets/images/kopi-susu.jpg',
    'Pisang Goreng Keju' => 'assets/images/pisang-goreng.jpg',
    _ => '',
  };

  void _subscribeToOrders() {
    final client = supabaseClient;
    final restaurantId = currentRestaurantId;
    if (client == null || restaurantId == null) return;
    if (_ordersChannel != null) {
      client.removeChannel(_ordersChannel!);
    }
    _ordersChannel = client.channel('restaurant-orders-$restaurantId')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'restaurant_orders',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'restaurant_id',
          value: restaurantId,
        ),
        callback: (_) => _refreshFromRealtime(),
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'restaurant_order_lines',
        callback: (_) => _refreshFromRealtime(),
      )
      ..subscribe();
  }

  void _refreshFromRealtime() {
    unawaited(
      _loadRestaurantData().catchError((Object error) {
        dataError = error.toString();
        loadingData = false;
        notifyListeners();
      }),
    );
  }

  Future<void> refreshData() async {
    if (hasBackend && currentRestaurantId != null) await _loadRestaurantData();
  }

  Future<bool> seedDemoData() async {
    if (!hasBackend ||
        role != UserRole.owner ||
        currentMembershipRole != 'owner' ||
        currentRestaurantId == null) {
      throw StateError(
        'Data demo hanya bisa dimuat oleh Owner restoran aktif.',
      );
    }

    isSeedingDemoData = true;
    notifyListeners();
    try {
      final result = await supabaseClient!.rpc(
        'seed_demo_restaurant_data',
        params: {'p_restaurant_id': currentRestaurantId},
      );
      demoDataPromptDismissed = true;
      await refreshData();
      return result is Map && result['already_seeded'] == true;
    } finally {
      isSeedingDemoData = false;
      notifyListeners();
    }
  }

  Future<void> saveRestaurant({
    required String name,
    required String phone,
    required String address,
  }) async {
    if (hasBackend) {
      if (!canManageRestaurant) {
        throw StateError('Akses Owner atau Manager diperlukan.');
      }
      await supabaseClient!
          .from('restaurants')
          .update({
            'name': name.trim(),
            'phone': phone.trim().isEmpty ? null : phone.trim(),
            'address': address.trim().isEmpty ? null : address.trim(),
          })
          .eq('id', currentRestaurantId!);
    }
    currentRestaurantName = name.trim();
    currentRestaurantPhone = phone.trim();
    currentRestaurantAddress = address.trim();
    notifyListeners();
  }

  Future<String> uploadRestaurantImage(XFile file, {required bool logo}) async {
    final client = supabaseClient!;
    final restaurantId = currentRestaurantId;
    if (restaurantId == null) {
      throw StateError('Pilih restoran yang aktif terlebih dahulu.');
    }
    if (!canManageRestaurant) {
      throw StateError('Akses Owner atau Manager diperlukan.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > 2 * 1024 * 1024) {
      throw StateError('Ukuran foto maksimal 2 MB.');
    }
    final extension = file.name.split('.').last.toLowerCase();
    if (!const ['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
      throw StateError('Format foto harus JPG, PNG, atau WebP.');
    }
    final path =
        '$restaurantId/${DateTime.now().microsecondsSinceEpoch}.$extension';
    final mimeSubtype = extension == 'jpg' ? 'jpeg' : extension;
    await client.storage
        .from('restaurant-media')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: 'image/$mimeSubtype',
            upsert: true,
          ),
        );
    final url = client.storage.from('restaurant-media').getPublicUrl(path);
    if (logo) {
      await client
          .from('restaurants')
          .update({'logo_url': url})
          .eq('id', currentRestaurantId!);
      currentRestaurantLogo = url;
    }
    notifyListeners();
    return url;
  }

  String _avatarPrefsKey() {
    final userKey = supabaseClient?.auth.currentUser?.id ?? role.name;
    return 'klikmeja_avatar_$userKey';
  }

  Future<void> _loadLocalAvatar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = prefs.getString(_avatarPrefsKey());
      if (encoded != null && encoded.isNotEmpty) {
        currentUserAvatarBytes = base64Decode(encoded);
        notifyListeners();
      }
    } catch (_) {
      // Ignore corrupt local avatar cache.
    }
  }

  Future<void> updateUserAvatar(XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.length > 2 * 1024 * 1024) {
      throw StateError('Ukuran foto maksimal 2 MB.');
    }
    final extension = file.name.split('.').last.toLowerCase();
    if (!const ['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
      throw StateError('Format foto harus JPG, PNG, atau WebP.');
    }
    currentUserAvatarBytes = bytes;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_avatarPrefsKey(), base64Encode(bytes));
    notifyListeners();

    final client = supabaseClient;
    final user = client?.auth.currentUser;
    final restaurantId = currentRestaurantId;
    if (client != null &&
        user != null &&
        restaurantId != null &&
        canManageRestaurant) {
      try {
        final mimeSubtype = extension == 'jpg' ? 'jpeg' : extension;
        final path = '$restaurantId/avatars/${user.id}.$extension';
        await client.storage
            .from('restaurant-media')
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(
                contentType: 'image/$mimeSubtype',
                upsert: true,
              ),
            );
        final url = client.storage.from('restaurant-media').getPublicUrl(path);
        final busted = '$url?v=${DateTime.now().millisecondsSinceEpoch}';
        await client.auth.updateUser(
          UserAttributes(data: {'avatar_url': busted}),
        );
        currentUserAvatar = busted;
        notifyListeners();
      } catch (_) {
        // Keep local avatar cached on device when remote upload is unavailable.
      }
    }
  }

  Future<void> removeUserAvatar() async {
    currentUserAvatar = null;
    currentUserAvatarBytes = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_avatarPrefsKey());
    final client = supabaseClient;
    if (client?.auth.currentUser != null) {
      try {
        await client!.auth.updateUser(
          UserAttributes(data: {'avatar_url': ''}),
        );
      } catch (_) {
        // Local removal still applies.
      }
    }
    notifyListeners();
  }

  Future<void> signOut() async {
    if (_ordersChannel != null && supabaseClient != null) {
      await supabaseClient!.removeChannel(_ordersChannel!);
      _ordersChannel = null;
    }
    await supabaseClient?.auth.signOut();
    startupError = null;
    currentUserName = null;
    currentUserEmail = null;
    currentUserAvatar = null;
    currentUserAvatarBytes = null;
    currentRestaurantId = null;
    currentRestaurantName = null;
    currentRestaurantSlug = null;
    currentRestaurantPhone = null;
    currentRestaurantAddress = null;
    currentRestaurantLogo = null;
    demoDataPromptDismissed = false;
    _aiHistoryKey = null;
    aiSessions.clear();
    aiActiveSessionId = null;
    aiPrompt = '';
    aiAnswer = null;
    aiError = null;
    aiCurrentModel = 'openrouter/free';
    aiUsageUsed = null;
    aiUsageLimit = null;
    aiUsageRemaining = null;
    aiStatusError = null;
    aiHistoryError = null;
    aiLoading = false;
    _aiRequestId++;
    verificationEmail = null;
    currentMembershipRole = 'owner';
    dataError = null;
    reportSales = 0;
    reportOrderCount = 0;
    reportTopItems = [];
    reportError = null;
    reportLoading = false;
    reportLoaded = false;
    _reportRequestId++;
    if (hasBackend) {
      orders.clear();
      menuItems.clear();
      employees.clear();
      restaurantTables.clear();
      menuCategories
        ..clear()
        ..addAll(['Makanan', 'Minuman', 'Camilan']);
    }
    screen = AppScreen.login;
    notifyListeners();
  }

  void navigate(AppScreen destination) {
    screen = destination;
    if (destination == AppScreen.report && hasBackend) loadReport();
    notifyListeners();
  }

  void selectOrder(String id) {
    selectedOrderId = id;
    screen = AppScreen.orderDetail;
    notifyListeners();
  }

  Future<void> updateOrderStatus(OrderStatus status) async {
    final index = orders.indexWhere((order) => order.id == selectedOrderId);
    if (index == -1) return;
    if (hasBackend) {
      await supabaseClient!.rpc(
        'change_order_status',
        params: {
          'p_order_id': selectedOrderId,
          'p_status': switch (status) {
            OrderStatus.awaitingPayment => 'awaiting_payment',
            OrderStatus.waitingQueue => 'waiting_queue',
            OrderStatus.processing => 'processing',
            OrderStatus.ready => 'ready',
            OrderStatus.delivered => 'delivered',
            OrderStatus.cancelled => 'cancelled',
          },
        },
      );
      await refreshData();
      return;
    }
    orders[index] = orders[index].copyWith(status: status);
    notifyListeners();
  }

  void setOrderTab(String tab) {
    orderTab = tab;
    orderFilter = 'Semua';
    notifyListeners();
  }

  void setOrderFilter(String filter) {
    orderFilter = filter;
    notifyListeners();
  }

  void setMenuFilter(String filter) {
    menuFilter = filter;
    notifyListeners();
  }

  void setReportPeriod(String period) {
    reportPeriod = period;
    if (hasBackend) loadReport();
    notifyListeners();
  }

  void setReviewFilter(String filter) {
    reviewFilter = filter;
    notifyListeners();
  }

  Future<void> toggleMenuAvailability(String id) async {
    final index = menuItems.indexWhere((item) => item.id == id);
    if (index == -1) return;
    if (hasBackend) {
      if (!canManageRestaurant) {
        throw StateError('Akses Owner atau Manager diperlukan.');
      }
      final available = !menuItems[index].available;
      await supabaseClient!
          .from('menu_items')
          .update({'available': available})
          .eq('id', id)
          .eq('restaurant_id', currentRestaurantId!);
      menuItems[index] = menuItems[index].copyWith(available: available);
      notifyListeners();
      return;
    }
    menuItems[index] = menuItems[index].copyWith(
      available: !menuItems[index].available,
    );
    notifyListeners();
  }

  void startMenuEdit(String? id) {
    editingMenuId = id;
    screen = AppScreen.menuForm;
    notifyListeners();
  }

  void startEmployeeEdit(RestaurantEmployee? employee) {
    editingEmployeeId = employee?.id;
    screen = AppScreen.employeeForm;
    notifyListeners();
  }

  Future<void> saveMenu({
    required String name,
    required String category,
    required int price,
    required String description,
    required bool available,
    String? photoUrl,
  }) {
    if (hasBackend) {
      return _saveMenuLive(
        name,
        category,
        price,
        description,
        available,
        photoUrl,
      );
    }
    if (editingMenuId == null) {
      menuItems.add(
        MenuItem(
          id: 'M-${(menuItems.length + 1).toString().padLeft(2, '0')}',
          name: name,
          category: category,
          price: price,
          description: description,
          image: photoUrl ?? 'assets/images/nasi-goreng.jpg',
          available: available,
        ),
      );
    } else {
      final index = menuItems.indexWhere((item) => item.id == editingMenuId);
      if (index != -1) {
        menuItems[index] = menuItems[index].copyWith(
          name: name,
          category: category,
          price: price,
          description: description,
          available: available,
        );
      }
    }
    editingMenuId = null;
    screen = AppScreen.menu;
    notifyListeners();
    return Future.value();
  }

  Future<void> _saveMenuLive(
    String name,
    String category,
    int price,
    String description,
    bool available,
    String? photoUrl,
  ) async {
    if (!canManageRestaurant) {
      throw StateError('Akses Owner atau Manager diperlukan.');
    }
    final values = {
      'restaurant_id': currentRestaurantId,
      'name': name.trim(),
      'category': category,
      'price': price,
      'description': description.trim(),
      'available': available,
      'photo_url': photoUrl,
    };
    if (editingMenuId == null) {
      await supabaseClient!.from('menu_items').insert(values);
    } else {
      values.remove('restaurant_id');
      await supabaseClient!
          .from('menu_items')
          .update(values)
          .eq('id', editingMenuId!)
          .eq('restaurant_id', currentRestaurantId!);
    }
    editingMenuId = null;
    screen = AppScreen.menu;
    await _loadRestaurantData();
  }

  Future<void> archiveMenu(String id) async {
    if (hasBackend) {
      if (!canManageRestaurant) {
        throw StateError('Akses Owner atau Manager diperlukan.');
      }
      await supabaseClient!
          .from('menu_items')
          .update({'archived_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', id)
          .eq('restaurant_id', currentRestaurantId!);
    }
    menuItems.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  Future<void> addMenuCategory(String name) async {
    final category = name.trim();
    if (category.isEmpty) throw StateError('Nama kategori wajib diisi.');
    if (menuCategories.any(
      (value) => value.toLowerCase() == category.toLowerCase(),
    )) {
      throw StateError('Kategori sudah tersedia.');
    }
    if (hasBackend) {
      if (!canManageRestaurant) {
        throw StateError('Akses Owner atau Manager diperlukan.');
      }
      await supabaseClient!.from('restaurant_menu_categories').insert({
        'restaurant_id': currentRestaurantId,
        'name': category,
      });
    }
    menuCategories.add(category);
    menuCategories.sort();
    notifyListeners();
  }

  Future<void> deleteMenuCategory(String category) async {
    if (const {'Makanan', 'Minuman', 'Camilan'}.contains(category)) {
      throw StateError('Kategori bawaan tidak dapat dihapus.');
    }
    if (menuItems.any((item) => item.category == category)) {
      throw StateError(
        'Pindahkan atau arsipkan menu dalam kategori ini terlebih dahulu.',
      );
    }
    if (hasBackend) {
      if (!canManageRestaurant) {
        throw StateError('Akses Owner atau Manager diperlukan.');
      }
      await supabaseClient!
          .from('restaurant_menu_categories')
          .delete()
          .eq('restaurant_id', currentRestaurantId!)
          .eq('name', category);
    }
    menuCategories.remove(category);
    if (menuFilter == category) menuFilter = 'Semua';
    notifyListeners();
  }

  Future<void> toggleEmployee(int index) async {
    if (hasBackend) {
      final employee = employees[index];
      await supabaseClient!.rpc(
        'manage_restaurant_member',
        params: {
          'p_member_id': employee.id,
          'p_action': employee.active ? 'deactivate' : 'reactivate',
        },
      );
      await _loadRestaurantData();
      return;
    }
    employees[index] = employees[index].copyWith(
      active: !employees[index].active,
    );
    notifyListeners();
  }

  Future<void> addEmployee({
    required String name,
    required String job,
    required String shift,
    required String email,
    required String phone,
    String role = 'cashier',
    String? password,
  }) {
    if (hasBackend) {
      if (password != null && password.isNotEmpty) {
        return _createEmployeeAccount(
          name: name,
          job: job,
          shift: shift,
          email: email,
          phone: phone,
          role: role,
          password: password,
        );
      }
      return _inviteEmployee(name, job, shift, email, phone, role);
    }
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();
    employees.add(
      RestaurantEmployee(
        name: name,
        job: job,
        shift: shift,
        email: email,
        initials: initials,
        phone: phone,
      ),
    );
    screen = AppScreen.employees;
    notifyListeners();
    return Future.value();
  }

  Future<void> _createEmployeeAccount({
    required String name,
    required String job,
    required String shift,
    required String email,
    required String phone,
    required String role,
    required String password,
  }) async {
    if (!canManageRestaurant) {
      throw StateError('Akses Owner atau Manager diperlukan.');
    }
    try {
      final response = await supabaseClient!.functions
          .invoke(
            'create-employee',
            body: {
              'restaurantId': currentRestaurantId,
              'email': email.trim(),
              'password': password,
              'fullName': name.trim(),
              'phone': phone.trim(),
              'jobTitle': job.trim(),
              'shift': shift.trim(),
              'role': role,
            },
          )
          .timeout(const Duration(seconds: 20));
      final data = response.data;
      if (response.status < 200 || response.status >= 300) {
        final msg = data is Map && data['error'] is String
            ? data['error'] as String
            : 'Gagal mendaftarkan karyawan.';
        throw StateError(msg);
      }
    } on FunctionException catch (error) {
      final details = error.details;
      final msg = details is Map && details['error'] is String
          ? details['error'] as String
          : 'Gagal mendaftarkan karyawan (HTTP ${error.status}).';
      throw StateError(msg);
    }
    screen = AppScreen.employees;
    await _loadRestaurantData();
  }

  Future<void> _inviteEmployee(
    String name,
    String job,
    String shift,
    String email,
    String phone,
    String role,
  ) async {
    if (!canManageRestaurant) {
      throw StateError('Akses Owner atau Manager diperlukan.');
    }
    await supabaseClient!.rpc(
      'invite_restaurant_employee',
      params: {
        'p_restaurant_id': currentRestaurantId,
        'p_email': email.trim(),
        'p_full_name': name.trim(),
        'p_phone': phone.trim(),
        'p_role': role,
        'p_job_title': job.trim(),
        'p_shift': shift.trim(),
      },
    );
    screen = AppScreen.employees;
    await _loadRestaurantData();
  }

  Future<void> updateEmployee(
    RestaurantEmployee employee, {
    required String name,
    required String phone,
    required String job,
    required String shift,
    required String role,
  }) async {
    if (hasBackend) {
      await supabaseClient!.rpc(
        'manage_restaurant_member',
        params: {
          'p_member_id': employee.id,
          'p_action': 'update',
          'p_role': role,
          'p_full_name': name.trim(),
          'p_phone': phone.trim(),
          'p_job_title': job.trim(),
          'p_shift': shift.trim(),
        },
      );
      await _loadRestaurantData();
      return;
    }
    final index = employees.indexOf(employee);
    employees[index] = employee.copyWith(
      name: name,
      phone: phone,
      job: job,
      shift: shift,
      role: role,
    );
    notifyListeners();
  }

  Future<void> removeEmployee(RestaurantEmployee employee) async {
    if (hasBackend) {
      if (employee.invitationPending) {
        await supabaseClient!.rpc(
          'revoke_restaurant_invitation',
          params: {'p_invitation_id': employee.id},
        );
      } else {
        await supabaseClient!.rpc(
          'manage_restaurant_member',
          params: {'p_member_id': employee.id, 'p_action': 'remove'},
        );
      }
    }
    employees.remove(employee);
    notifyListeners();
  }

  RestaurantEmployee? get editingEmployee {
    for (final employee in employees) {
      if (employee.id == editingEmployeeId) return employee;
    }
    return null;
  }

  Future<void> addTable(String name) async {
    if (hasBackend) {
      if (!canManageRestaurant) {
        throw StateError('Akses Owner atau Manager diperlukan.');
      }
      await supabaseClient!.from('restaurant_tables').insert({
        'restaurant_id': currentRestaurantId,
        'name': name.trim(),
      });
      await refreshData();
    } else {
      restaurantTables.add(
        RestaurantTable(
          id: 'demo-${DateTime.now().microsecondsSinceEpoch}',
          name: name,
          qrToken: 'demo-${restaurantTables.length + 1}',
        ),
      );
      notifyListeners();
    }
  }

  Future<void> renameTable(String id, String name) async {
    if (hasBackend) {
      await supabaseClient!
          .from('restaurant_tables')
          .update({'name': name.trim()})
          .eq('id', id)
          .eq('restaurant_id', currentRestaurantId!);
      await refreshData();
    } else {
      final index = restaurantTables.indexWhere((table) => table.id == id);
      final old = restaurantTables[index];
      restaurantTables[index] = RestaurantTable(
        id: old.id,
        name: name,
        qrToken: old.qrToken,
      );
      notifyListeners();
    }
  }

  Future<void> deleteTable(String id) async {
    if (hasBackend) {
      await supabaseClient!
          .from('restaurant_tables')
          .delete()
          .eq('id', id)
          .eq('restaurant_id', currentRestaurantId!);
      await refreshData();
    } else {
      restaurantTables.removeWhere((table) => table.id == id);
      notifyListeners();
    }
  }

  Future<void> loadReport() async {
    if (!hasBackend || currentRestaurantId == null) return;
    final requestId = ++_reportRequestId;
    reportLoading = true;
    reportError = null;
    notifyListeners();
    final now = DateTime.now();
    final since = switch (reportPeriod) {
      'Hari ini' => DateTime(now.year, now.month, now.day),
      'Minggu ini' => DateTime(now.year, now.month, now.day - now.weekday + 1),
      'Tahun ini' => DateTime(now.year),
      _ => DateTime(now.year, now.month),
    };
    try {
      final report = await supabaseClient!.rpc(
        'restaurant_report',
        params: {'p_since': since.toUtc().toIso8601String()},
      ) as Map<String, dynamic>;
      if (requestId != _reportRequestId) return;
      reportSales = (report['sales'] as num).toInt();
      reportOrderCount = (report['orders'] as num).toInt();
      reportTopItems = (report['top_items'] as List)
          .cast<Map<String, dynamic>>();
      reportError = null;
    } catch (error) {
      if (requestId != _reportRequestId) return;
      reportError = error.toString();
    } finally {
      if (requestId == _reportRequestId) {
        reportLoading = false;
        reportLoaded = true;
        notifyListeners();
      }
    }
  }

  AppScreen _aiScreenForPrompt(String prompt) {
    final normalized = prompt.toLowerCase();
    if (normalized.contains('ulasan') || normalized.contains('review')) {
      return AppScreen.aiReviews;
    }
    if (normalized.contains('jual') ||
        normalized.contains('menu') ||
        normalized.contains('penjualan')) {
      return AppScreen.aiSales;
    }
    return AppScreen.aiSummary;
  }

  void _sortAiSessions() {
    aiSessions.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  void _trimAiHistory() {
    var total = aiSessions.fold<int>(
      0,
      (sum, session) => sum + session.turns.length,
    );
    while (total > 50 && aiSessions.isNotEmpty) {
      final oldest = aiSessions.last;
      if (oldest.id == aiActiveSessionId && oldest.turns.length == 1) break;
      oldest.turns.removeAt(0);
      total--;
      if (oldest.turns.isEmpty) aiSessions.removeLast();
    }
  }

  void _syncAiFieldsFromActiveSession() {
    final session = aiActiveSessionId == null ? null : activeAiSession;
    final latest = session == null || session.turns.isEmpty
        ? null
        : session.turns.last;
    aiPrompt = session == null
        ? ''
        : session.turns.isNotEmpty
        ? session.turns.first.prompt
        : session.title;
    aiAnswer = latest?.answer;
    aiError = latest?.error;
  }

  void startNewAiChat() {
    aiActiveSessionId = null;
    aiPrompt = '';
    aiAnswer = null;
    aiError = null;
    screen = AppScreen.ai;
    notifyListeners();
  }

  void openAiSession(String sessionId) {
    if (aiSessions.isEmpty) return;
    final session = aiSessions.firstWhere(
      (item) => item.id == sessionId,
      orElse: () => aiSessions.first,
    );
    aiActiveSessionId = session.id;
    _syncAiFieldsFromActiveSession();
    screen = _aiScreenForPrompt(aiPrompt);
    notifyListeners();
  }

  void deleteAiSession(String sessionId) {
    final wasActive = aiActiveSessionId == sessionId;
    aiSessions.removeWhere((session) => session.id == sessionId);
    if (wasActive) {
      if (aiLoading) {
        _aiRequestId++;
        aiLoading = false;
      }
      aiActiveSessionId = null;
      _syncAiFieldsFromActiveSession();
      screen = AppScreen.ai;
    } else if (aiActiveSessionId == null) {
      _syncAiFieldsFromActiveSession();
    }
    _persistAiHistory();
    notifyListeners();
  }

  void deleteAllAiHistory() {
    aiSessions.clear();
    aiActiveSessionId = null;
    aiPrompt = '';
    aiAnswer = null;
    aiError = null;
    _aiRequestId++;
    aiLoading = false;
    _persistAiHistory();
    notifyListeners();
  }

  void askAi(String prompt, {bool newSession = false}) {
    final clean = prompt.trim();
    if (aiLoading || clean.isEmpty) return;
    aiPrompt = clean;
    aiAnswer = null;
    aiError = null;
    final now = DateTime.now();
    AiChatSession? session = newSession || aiActiveSessionId == null
        ? null
        : aiSessions.firstWhere(
            (item) => item.id == aiActiveSessionId,
            orElse: () => aiSessions.first,
          );
    if (session == null) {
      session = AiChatSession(
        id: 'chat-${now.microsecondsSinceEpoch}-${++_aiSessionSeq}',
        title: clean,
        createdAt: now,
        updatedAt: now,
        turns: [],
      );
      aiSessions.insert(0, session);
      aiActiveSessionId = session.id;
    }
    final turn = AiConversation(
      id: 'turn-${now.microsecondsSinceEpoch}-${++_aiSessionSeq}',
      prompt: clean,
      createdAt: now,
      answer: hasBackend ? null : 'Mode demo: sambungkan Supabase untuk mendapatkan analisis dari data restoran.',
      model: hasBackend ? null : 'Demo',
    );
    session.turns.add(turn);
    session.updatedAt = now;
    _sortAiSessions();
    _trimAiHistory();
    screen = _aiScreenForPrompt(clean);
    if (hasBackend) {
      aiLoading = true;
      final requestId = ++_aiRequestId;
      unawaited(_requestAiAnswer(clean, turn.id, requestId));
    } else {
      aiAnswer = turn.answer;
    }
    _persistAiHistory();
    notifyListeners();
  }

  void retryAiTurn(String turnId) {
    if (aiLoading) return;
    AiChatSession? targetSession;
    AiConversation? targetTurn;
    for (final session in aiSessions) {
      for (final turn in session.turns) {
        if (turn.id == turnId) {
          targetSession = session;
          targetTurn = turn;
          break;
        }
      }
      if (targetTurn != null) break;
    }
    if (targetSession == null || targetTurn == null) return;
    final index = targetSession.turns.indexWhere((turn) => turn.id == turnId);
    final cleared = AiConversation(
      id: targetTurn.id,
      prompt: targetTurn.prompt,
      createdAt: targetTurn.createdAt,
    );
    targetSession.turns[index] = cleared;
    targetSession.updatedAt = DateTime.now();
    _sortAiSessions();
    aiActiveSessionId = targetSession.id;
    aiPrompt = cleared.prompt;
    aiAnswer = null;
    aiError = null;
    if (hasBackend) {
      aiLoading = true;
      final requestId = ++_aiRequestId;
      unawaited(_requestAiAnswer(cleared.prompt, cleared.id, requestId));
    } else {
      final demoAnswer =
          'Mode demo: sambungkan Supabase untuk mendapatkan analisis dari data restoran.';
      targetSession.turns[index] = cleared.copyWith(
        answer: demoAnswer,
        model: 'Demo',
      );
      aiAnswer = demoAnswer;
      _persistAiHistory();
    }
    notifyListeners();
  }

  void _applyAiTurnUpdate(
    String turnId,
    AiConversation Function(AiConversation) update,
  ) {
    for (final session in aiSessions) {
      final index = session.turns.indexWhere((turn) => turn.id == turnId);
      if (index >= 0) {
        session.turns[index] = update(session.turns[index]);
        session.updatedAt = DateTime.now();
        _sortAiSessions();
        return;
      }
    }
  }

  void cancelAiRequest() {
    if (!aiLoading) return;
    _aiRequestId++;
    aiLoading = false;
    final session = aiActiveSessionId == null ? null : activeAiSession;
    if (session != null && session.turns.isNotEmpty) {
      final last = session.turns.last;
      if (last.answer == null && last.error == null) {
        final message = 'Permintaan dibatalkan. Ketuk Coba lagi untuk mengulang.';
        session.turns[session.turns.length - 1] = last.copyWith(error: message);
        aiError = message;
        _persistAiHistory();
      }
    }
    notifyListeners();
  }

  Future<void> _requestAiAnswer(
    String prompt,
    String turnId,
    int requestId,
  ) async {
    try {
      final response = await supabaseClient!.functions
          .invoke('restaurant-ai', body: {'prompt': prompt})
          .timeout(const Duration(seconds: 35));
      if (requestId != _aiRequestId) return;
      final data = response.data;
      if (response.status < 200 ||
          response.status >= 300 ||
          data is! Map ||
          data['answer'] is! String) {
        final message = data is Map && data['error'] is String
            ? data['error'] as String
            : 'AI tidak mengembalikan jawaban yang valid.';
        throw StateError(message);
      }
      final trimmed = (data['answer'] as String).trim();
      if (trimmed.isEmpty) {
        aiAnswer = null;
        throw StateError('AI mengembalikan jawaban kosong. Coba lagi.');
      }
      aiAnswer = trimmed;
      if (data['model'] is String) aiCurrentModel = data['model'] as String;
      _updateAiUsage(data['usage']);
    } on TimeoutException {
      if (requestId != _aiRequestId) return;
      aiError = 'Layanan AI terlalu lama merespons. Coba lagi sebentar.';
    } on FunctionException catch (error) {
      if (requestId != _aiRequestId) return;
      final details = error.details;
      if (details is Map) _updateAiUsage(details['usage']);
      aiError = details is Map && details['error'] is String
          ? details['error'] as String
          : error.status == 429
          ? 'Model gratis sedang mencapai batas. Tunggu sebentar lalu coba lagi.'
          : 'KlikMeja AI gagal merespons (HTTP ${error.status}). Coba lagi.';
    } catch (error) {
      if (requestId != _aiRequestId) return;
      aiError = error.toString().replaceFirst('Bad state: ', '');
    } finally {
      if (requestId == _aiRequestId) {
        _applyAiTurnUpdate(
          turnId,
          (turn) => turn.copyWith(
            answer: aiAnswer,
            error: aiError,
            model: aiCurrentModel,
          ),
        );
        aiLoading = false;
        _persistAiHistory();
        notifyListeners();
        if (hasBackend) {
          unawaited(loadAiStatus(force: true));
        }
      }
    }
  }

  Future<void> loadAiStatus({bool force = false}) async {
    if (!hasBackend || currentRestaurantId == null) return;
    if (aiStatusLoading && !force) return;
    aiStatusLoading = true;
    aiStatusError = null;
    notifyListeners();
    try {
      final response = await supabaseClient!.functions
          .invoke('restaurant-ai', body: {'action': 'status'})
          .timeout(const Duration(seconds: 12));
      final data = response.data;
      if (response.status < 200 ||
          response.status >= 300 ||
          data is! Map ||
          data['model'] is! String) {
        throw StateError(
          data is Map && data['error'] is String
              ? data['error'] as String
              : 'Status KlikMeja AI tidak tersedia.',
        );
      }
      aiCurrentModel = data['model'] as String;
      _updateAiUsage(data['usage']);
    } on FunctionException catch (error) {
      final details = error.details;
      aiStatusError = details is Map && details['error'] is String
          ? details['error'] as String
          : 'Status KlikMeja AI gagal dimuat (HTTP ${error.status}).';
    } catch (error) {
      aiStatusError = error.toString().replaceFirst('Bad state: ', '');
    } finally {
      aiStatusLoading = false;
      notifyListeners();
    }
  }

  void _updateAiUsage(dynamic usage) {
    if (usage is! Map) {
      aiUsageUsed = null;
      aiUsageLimit = null;
      aiUsageRemaining = null;
      return;
    }
    aiUsageUsed = (usage['used'] as num?)?.toInt();
    aiUsageLimit = (usage['limit'] as num?)?.toInt();
    aiUsageRemaining = (usage['remaining'] as num?)?.toInt();
  }

  Future<void> _loadAiHistory(String userId, String restaurantId) async {
    final key = 'klikmeja_ai_history_${userId}_$restaurantId';
    _aiHistoryKey = key;
    aiSessions.clear();
    aiActiveSessionId = null;
    aiPrompt = '';
    aiAnswer = null;
    aiError = null;
    aiHistoryError = null;
    aiCurrentModel = 'openrouter/free';
    try {
      final preferences = await SharedPreferences.getInstance();
      final encoded = preferences.getString(key);
      if (encoded == null) return;
      final decoded = jsonDecode(encoded);
      if (decoded is Map) {
        final sessions = decoded['sessions'];
        if (sessions is! List) {
          throw const FormatException('Expected saved AI sessions list.');
        }
        aiSessions.addAll(
          sessions.map((entry) {
            if (entry is! Map) {
              throw const FormatException('Invalid saved AI chat session.');
            }
            return AiChatSession.fromJson(Map<String, dynamic>.from(entry));
          }),
        );
      } else if (decoded is List) {
        final legacyTurns = decoded.map((entry) {
          if (entry is! Map) {
            throw const FormatException('Invalid saved AI conversation.');
          }
          return AiConversation.fromJson(Map<String, dynamic>.from(entry));
        }).toList();
        legacyTurns.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        if (legacyTurns.isNotEmpty) {
          aiSessions.add(
            AiChatSession(
              id: 'chat-legacy-${legacyTurns.first.createdAt.microsecondsSinceEpoch}',
              title: legacyTurns.first.prompt,
              createdAt: legacyTurns.first.createdAt,
              updatedAt: legacyTurns.last.createdAt,
              turns: legacyTurns,
            ),
          );
          _persistAiHistory();
        }
      } else {
        throw const FormatException('Expected saved AI history.');
      }
      _sortAiSessions();
      var healedOrphaned = false;
      for (final session in aiSessions) {
        for (var i = 0; i < session.turns.length; i++) {
          final turn = session.turns[i];
          if (turn.answer == null && turn.error == null) {
            session.turns[i] = turn.copyWith(
              error: 'Permintaan sebelumnya terhenti. Ketuk Coba lagi.',
            );
            healedOrphaned = true;
          }
        }
      }
      if (healedOrphaned) _persistAiHistory();
      if (aiSessions.isNotEmpty) {
        aiActiveSessionId = aiSessions.first.id;
        _syncAiFieldsFromActiveSession();
      }
    } catch (error) {
      aiHistoryError = 'Riwayat AI tersimpan tidak dapat dibaca.';
      debugPrint('Could not load KlikMeja AI history: $error');
    }
  }

  void _persistAiHistory() {
    final key = _aiHistoryKey;
    if (key == null) return;
    _sortAiSessions();
    final payload = jsonEncode({
      'version': 2,
      'sessions': aiSessions.map((session) => session.toJson()).toList(),
    });
    unawaited(() async {
      try {
        final preferences = await SharedPreferences.getInstance();
        final saved = await preferences.setString(key, payload);
        if (!saved) throw StateError('Local storage rejected AI history.');
        aiHistoryError = null;
      } catch (error) {
        aiHistoryError = 'Riwayat AI gagal disimpan di perangkat.';
        debugPrint('Could not save KlikMeja AI history: $error');
      }
      notifyListeners();
    }());
  }
}
