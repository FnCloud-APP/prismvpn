typedef Json = Map<String, dynamic>;

class PanelNotice {
  const PanelNotice(
    this.id,
    this.title,
    this.content,
    this.createdAt,
    this.updatedAt, {
    this.sourceKey,
  });
  final int id;
  final String title;
  final String content;
  final int createdAt;
  final int updatedAt;
  final String? sourceKey;
  String get readKey => sourceKey ?? '$id:$updatedAt';
  factory PanelNotice.fromJson(Json json) => PanelNotice(
    numberOf(json['id']),
    json['title']?.toString() ?? '',
    json['content']?.toString() ?? '',
    numberOf(json['created_at']),
    numberOf(json['updated_at']),
  );
}

Json objectOf(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};
int numberOf(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

class PanelFailure implements Exception {
  final String code;
  final String? message;
  final bool unauthorized;
  final int? statusCode;
  const PanelFailure(
    this.code, {
    this.message,
    this.unauthorized = false,
    this.statusCode,
  });
  @override
  String toString() => message ?? code;
}

class PanelSession {
  final String email;
  final String authorization;
  final String domain;
  const PanelSession(this.email, this.authorization, this.domain);

  Json toJson() => {
    'email': email,
    'authorization': authorization,
    'domain': domain,
  };
  static PanelSession? parse(dynamic value) {
    final data = objectOf(value);
    final auth = data['authorization'];
    if (auth is! String ||
        auth.trim().isEmpty ||
        auth == 'null' ||
        auth == 'undefined') {
      return null;
    }
    if (data['email'] is! String || data['domain'] is! String) return null;
    return PanelSession(
      data['email'] as String,
      auth,
      data['domain'] as String,
    );
  }
}

class PanelPlan {
  final int id;
  final String name;
  final int trafficGb;
  final Map<String, int> prices;
  const PanelPlan(this.id, this.name, this.trafficGb, this.prices);

  static const periods = [
    'month_price',
    'quarter_price',
    'half_year_price',
    'year_price',
    'two_year_price',
    'three_year_price',
    'onetime_price',
  ];

  factory PanelPlan.fromJson(Json data) => PanelPlan(
    numberOf(data['id']),
    data['name']?.toString() ?? '',
    numberOf(data['transfer_enable']),
    {
      for (final key in periods)
        if (data[key] != null && numberOf(data[key]) >= 0)
          key: numberOf(data[key]),
    },
  );
}

class PanelSubscription {
  final String url;
  final String planName;
  final int? planId;
  final int total;
  final int used;
  final int? expiresAt;
  const PanelSubscription({
    required this.url,
    required this.planName,
    this.planId,
    this.total = 0,
    this.used = 0,
    this.expiresAt,
  });

  factory PanelSubscription.fromJson(Json data) => PanelSubscription(
    url: data['subscribe_url']?.toString() ?? '',
    planName: objectOf(data['plan'])['name']?.toString() ?? '',
    planId: data['plan_id'] == null ? null : numberOf(data['plan_id']),
    total: numberOf(data['transfer_enable']),
    used: numberOf(data['u']) + numberOf(data['d']),
    expiresAt: data['expired_at'] == null ? null : numberOf(data['expired_at']),
  );

  bool get hasPlan => planId != null && planId! > 0;
  bool get expired =>
      expiresAt != null &&
      expiresAt! > 0 &&
      expiresAt! <= DateTime.now().millisecondsSinceEpoch ~/ 1000;
  bool get usable => hasPlan && !expired && total > used;
}

class PanelOrder {
  final String tradeNo;
  final String planName;
  final String period;
  final int amount;
  final int status;
  const PanelOrder(
    this.tradeNo,
    this.planName,
    this.period,
    this.amount,
    this.status,
  );
  factory PanelOrder.fromJson(Json data) => PanelOrder(
    data['trade_no']?.toString() ?? '',
    objectOf(data['plan'])['name']?.toString() ?? '',
    data['period']?.toString() ?? '',
    numberOf(data['total_amount']),
    numberOf(data['status']),
  );
}

class PanelPaymentMethod {
  final int id;
  final String name;
  final int fixedFee;
  final double percentFee;
  const PanelPaymentMethod(this.id, this.name, this.fixedFee, this.percentFee);
  factory PanelPaymentMethod.fromJson(Json data) => PanelPaymentMethod(
    numberOf(data['id']),
    data['name']?.toString() ?? '',
    numberOf(data['handling_fee_fixed']),
    double.tryParse('${data['handling_fee_percent']}') ?? 0,
  );
  int total(int amount) =>
      amount <= 0 ? 0 : amount + (amount * percentFee / 100 + fixedFee).round();
}

enum PanelCheckoutKind { paid, qr, url }

class PanelCheckout {
  final PanelCheckoutKind kind;
  final String? payload;
  const PanelCheckout(this.kind, [this.payload]);
  factory PanelCheckout.parse(dynamic value) {
    if (value == true) return const PanelCheckout(PanelCheckoutKind.paid);
    final data = objectOf(value);
    if (!data.containsKey('type') && data.containsKey('data')) {
      return PanelCheckout.parse(data['data']);
    }
    final type = data['type'];
    final payload = data['data'];
    if (type == -1 && payload == true) {
      return const PanelCheckout(PanelCheckoutKind.paid);
    }
    if ((type == 0 || type == 1) && payload is String && payload.isNotEmpty) {
      return PanelCheckout(
        type == 0 ? PanelCheckoutKind.qr : PanelCheckoutKind.url,
        payload,
      );
    }
    throw PanelFailure(type == 2 ? 'paymentUnsupported' : 'invalidResponse');
  }
}
