import 'api.dart';
import 'models.dart';

List<Json> panelRows(dynamic value) {
  if (value is! List) throw const PanelFailure('invalidResponse');
  return value.map(objectOf).toList();
}

int? panelAmountCents(String value) {
  final input = value.trim();
  if (!RegExp(r'^\d{1,7}(\.\d{1,2})?$').hasMatch(input)) return null;
  final parts = input.split('.');
  final cents =
      int.parse(parts.first) * 100 +
      (parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0')));
  return cents > 0 ? cents : null;
}

extension PanelAccountApi on PanelApi {
  Future<void> accountMutation(String path, {Json? data}) async {
    if (await request(path, data: data) != true) {
      throw const PanelFailure('invalidResponse');
    }
  }

  Future<List<Json>> accountList(String path) async =>
      panelRows(await request(path));
  Future<void> redeemGift(String code) async {
    dynamic result;
    try {
      result = await request(
        'user/redeemgiftcard',
        data: {'giftcard': code.trim()},
      );
    } on PanelFailure catch (error) {
      if (error.statusCode != 404 && error.statusCode != 405) rethrow;
      result = await request(
        'user/gift-card/redeem',
        data: {'code': code.trim()},
      );
    }
    if (result != true &&
        (result is! Map || result.isEmpty || result['success'] == false)) {
      throw const PanelFailure('invalidResponse');
    }
  }

  Future<List<Json>> documents(String language) async {
    final data = await request(
      'user/knowledge/fetch',
      query: {'language': language},
    );
    if (data is List) return panelRows(data);
    if (data is! Map) throw const PanelFailure('invalidResponse');
    return [
      for (final entry in data.entries)
        for (final item in panelRows(entry.value))
          {...item, 'category': entry.key.toString()},
    ];
  }
}
