enum UserRole { owner, staff }

enum OrderStatus {
  awaitingPayment,
  waitingQueue,
  processing,
  ready,
  delivered,
  cancelled,
}

extension OrderStatusLabel on OrderStatus {
  String get label => switch (this) {
    OrderStatus.awaitingPayment => 'Menunggu Pembayaran',
    OrderStatus.waitingQueue => 'Menunggu Antrean',
    OrderStatus.processing => 'Diproses',
    OrderStatus.ready => 'Siap Diantar',
    OrderStatus.delivered => 'Sudah Diantar',
    OrderStatus.cancelled => 'Dibatalkan',
  };
}

class OrderLine {
  const OrderLine({
    required this.name,
    required this.quantity,
    required this.price,
    this.image = '',
  });

  final String name;
  final int quantity;
  final int price;
  final String image;
}

class RestaurantOrder {
  const RestaurantOrder({
    required this.id,
    required this.table,
    required this.customer,
    required this.time,
    required this.total,
    required this.payment,
    required this.status,
    required this.lines,
    this.createdAt,
    this.displayNumber,
  });

  final String id;
  final String table;
  final String customer;
  final String time;
  final int total;
  final String payment;
  final OrderStatus status;
  final List<OrderLine> lines;
  final DateTime? createdAt;
  final String? displayNumber;

  RestaurantOrder copyWith({OrderStatus? status}) => RestaurantOrder(
    id: id,
    table: table,
    customer: customer,
    time: time,
    total: total,
    payment: payment,
    status: status ?? this.status,
    lines: lines,
    createdAt: createdAt,
    displayNumber: displayNumber,
  );
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.description,
    required this.image,
    this.available = true,
  });

  final String id;
  final String name;
  final String category;
  final int price;
  final String description;
  final String image;
  final bool available;

  MenuItem copyWith({
    String? name,
    String? category,
    int? price,
    String? description,
    bool? available,
  }) => MenuItem(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    price: price ?? this.price,
    description: description ?? this.description,
    image: image,
    available: available ?? this.available,
  );
}

class RestaurantEmployee {
  const RestaurantEmployee({
    required this.name,
    required this.job,
    required this.shift,
    required this.email,
    required this.initials,
    this.phone = '',
    this.active = true,
    this.id,
    this.role = 'cashier',
    this.invitationPending = false,
  });

  final String name;
  final String job;
  final String shift;
  final String email;
  final String initials;
  final String phone;
  final bool active;
  final String? id;
  final String role;
  final bool invitationPending;

  RestaurantEmployee copyWith({
    String? name,
    String? job,
    String? shift,
    String? email,
    String? phone,
    bool? active,
    String? id,
    String? role,
    bool? invitationPending,
  }) => RestaurantEmployee(
    name: name ?? this.name,
    job: job ?? this.job,
    shift: shift ?? this.shift,
    email: email ?? this.email,
    initials: (name ?? this.name)
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join(),
    phone: phone ?? this.phone,
    active: active ?? this.active,
    id: id ?? this.id,
    role: role ?? this.role,
    invitationPending: invitationPending ?? this.invitationPending,
  );
}

class RestaurantTable {
  const RestaurantTable({
    required this.id,
    required this.name,
    required this.qrToken,
    this.active = true,
  });
  final String id;
  final String name;
  final String qrToken;
  final bool active;
}

class AiConversation {
  const AiConversation({
    required this.id,
    required this.prompt,
    required this.createdAt,
    this.answer,
    this.error,
    this.model,
  });

  final String id;
  final String prompt;
  final DateTime createdAt;
  final String? answer;
  final String? error;
  final String? model;

  AiConversation copyWith({String? answer, String? error, String? model}) =>
      AiConversation(
        id: id,
        prompt: prompt,
        createdAt: createdAt,
        answer: answer ?? this.answer,
        error: error ?? this.error,
        model: model ?? this.model,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'prompt': prompt,
    'createdAt': createdAt.toIso8601String(),
    'answer': answer,
    'error': error,
    'model': model,
  };

  factory AiConversation.fromJson(Map<String, dynamic> json) {
    final prompt = json['prompt'];
    final createdAt = DateTime.tryParse(json['createdAt'] as String? ?? '');
    if (prompt is! String || createdAt == null) {
      throw const FormatException('Invalid saved AI conversation.');
    }
    return AiConversation(
      id: json['id'] as String? ?? createdAt.microsecondsSinceEpoch.toString(),
      prompt: prompt,
      createdAt: createdAt,
      answer: json['answer'] as String?,
      error: json['error'] as String?,
      model: json['model'] as String?,
    );
  }
}

class AiChatSession {
  AiChatSession({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    required this.turns,
  });

  final String id;
  final String title;
  final DateTime createdAt;
  DateTime updatedAt;
  final List<AiConversation> turns;

  bool get hasError => turns.any((turn) => turn.error != null);

  AiChatSession copyWith({
    String? title,
    DateTime? updatedAt,
    List<AiConversation>? turns,
  }) => AiChatSession(
    id: id,
    title: title ?? this.title,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    turns: turns ?? this.turns,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'turns': turns.map((turn) => turn.toJson()).toList(),
  };

  factory AiChatSession.fromJson(Map<String, dynamic> json) {
    final title = json['title'];
    final createdAt = DateTime.tryParse(json['createdAt'] as String? ?? '');
    final updatedAt = DateTime.tryParse(json['updatedAt'] as String? ?? '');
    final rawTurns = json['turns'];
    if (title is! String ||
        createdAt == null ||
        updatedAt == null ||
        rawTurns is! List) {
      throw const FormatException('Invalid saved AI chat session.');
    }
    return AiChatSession(
      id: json['id'] as String? ?? createdAt.microsecondsSinceEpoch.toString(),
      title: title,
      createdAt: createdAt,
      updatedAt: updatedAt,
      turns: rawTurns.map((entry) {
        if (entry is! Map) {
          throw const FormatException('Invalid saved AI conversation.');
        }
        return AiConversation.fromJson(Map<String, dynamic>.from(entry));
      }).toList(),
    );
  }
}

enum AppScreen {
  login,
  ownerSignUp,
  emailVerification,
  restaurantSetup,
  home,
  orders,
  orderDetail,
  menu,
  menuForm,
  profile,
  employees,
  employeeForm,
  tables,
  report,
  reviews,
  ai,
  aiSales,
  aiReviews,
  aiSummary,
}
