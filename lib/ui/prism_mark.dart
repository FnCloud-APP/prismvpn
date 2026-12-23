import 'package:material_ui/material_ui.dart';

class PrismMark extends StatelessWidget {
  const PrismMark({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/icon.png',
    width: size,
    height: size,
    cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
    excludeFromSemantics: true,
    filterQuality: FilterQuality.high,
  );
}
