import 'package:fl_clash/common/context.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:material_ui/material_ui.dart';

String panelError(BuildContext context, Object error) {
  final l = context.appLocalizations;
  if (error is! PanelFailure) return l.v2OperationFailed;
  if (error.unauthorized) return l.v2SessionChanged;
  if (error.message != null) return error.message!;
  return switch (error.code) {
    'sessionChanged' => l.v2SessionChanged,
    'subscriptionUnavailable' => l.v2SubscriptionUnavailable,
    'paymentUnsupported' => l.v2PaymentUnsupported,
    'provisioning' => l.v2Provisioning,
    'orderClosed' => l.v2Cancelled,
    'couponPeriod' => l.v2CouponPeriod,
    'orderChanged' => l.v2OrderChanged,
    _ => l.v2OperationFailed,
  };
}

String panelPeriod(BuildContext context, String key) {
  final l = context.appLocalizations;
  return switch (key) {
    'month_price' => l.v2Month,
    'quarter_price' => l.v2Quarter,
    'half_year_price' => l.v2HalfYear,
    'year_price' => l.v2Year,
    'two_year_price' => l.v2TwoYear,
    'three_year_price' => l.v2ThreeYear,
    'onetime_price' => l.v2OneTime,
    _ => key,
  };
}

String panelOrderStatus(BuildContext context, int status) {
  final l = context.appLocalizations;
  return switch (status) {
    0 => l.v2Pending,
    1 => l.v2Provisioning,
    2 => l.v2Cancelled,
    3 => l.v2Completed,
    4 => l.v2Credited,
    _ => l.v2OperationFailed,
  };
}

String panelMoney(int cents) => '¥${(cents / 100).toStringAsFixed(2)}';

class PanelErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback retry;
  const PanelErrorView({super.key, required this.error, required this.retry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(panelError(context, error), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: retry,
            child: Text(context.appLocalizations.v2Refresh),
          ),
        ],
      ),
    ),
  );
}
