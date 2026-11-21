import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/services/v2board/controller.dart';
import 'package:fl_clash/services/v2board/models.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:material_ui/material_ui.dart';
import 'common.dart';
import 'account_style.dart';

class PanelDataPage<T> extends StatefulWidget {
  const PanelDataPage({
    super.key,
    required this.controller,
    required this.title,
    required this.load,
    required this.builder,
  });
  final PanelController controller;
  final String title;
  final Future<T> Function() load;
  final Widget Function(BuildContext, T, VoidCallback) builder;
  @override
  State<PanelDataPage<T>> createState() => _PanelDataPageState<T>();
}

class _PanelDataPageState<T> extends State<PanelDataPage<T>> {
  late Future<T> _data;
  late final PanelSession? _session;
  @override
  void initState() {
    super.initState();
    _session = widget.controller.session;
    _data = widget.load();
    widget.controller.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _reload() {
    if (mounted && identical(_session, widget.controller.session)) {
      setState(() {
        _data = widget.load();
      });
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrismAccountScaffold(
    title: widget.title,
    primaryAction: IconButtonData(
      glyph: AppGlyphs.refresh,
      tooltip: context.appLocalizations.v2Refresh,
      onPressed: _reload,
    ),
    body: !identical(_session, widget.controller.session)
        ? Center(child: Text(context.appLocalizations.v2SessionChanged))
        : FutureBuilder<T>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return PanelErrorView(error: snapshot.error!, retry: _reload);
              }
              if (!snapshot.hasData) {
                return Center(child: Text(context.appLocalizations.v2Empty));
              }
              return widget.builder(context, snapshot.data as T, _reload);
            },
          ),
  );
}

class PanelContent extends StatelessWidget {
  const PanelContent({super.key, required this.children, this.maxWidth = 1120});
  final List<Widget> children;
  final double maxWidth;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          context.sectionsTopPadding + 12,
          20,
          24 + context.bottomInset,
        ),
        children: children,
      ),
    ),
  );
}

class PanelActionButton extends StatefulWidget {
  const PanelActionButton({
    super.key,
    required this.label,
    required this.action,
    this.destructive = false,
    this.secondary = false,
  });
  final String label;
  final Future<void> Function() action;
  final bool destructive;
  final bool secondary;
  @override
  State<PanelActionButton> createState() => _PanelActionButtonState();
}

class _PanelActionButtonState extends State<PanelActionButton> {
  bool _busy = false;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    widthFactor: 1,
    child: FilledButton(
      style: widget.destructive || widget.secondary
          ? ButtonStyle(
              foregroundColor: WidgetStatePropertyAll(
                widget.destructive
                    ? Theme.of(context).colorScheme.error
                    : Theme.of(context).colorScheme.onSurface,
              ),
              backgroundColor: WidgetStatePropertyAll(
                widget.destructive
                    ? Theme.of(context).colorScheme.error.withValues(alpha: .08)
                    : Theme.of(context).colorScheme.surfaceContainer,
              ),
            )
          : null,
      onPressed: _busy
          ? null
          : () async {
              setState(() => _busy = true);
              try {
                await widget.action();
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(panelError(context, error))),
                  );
                }
              } finally {
                if (mounted) setState(() => _busy = false);
              }
            },
      child: Text(_busy ? context.appLocalizations.loading : widget.label),
    ),
  );
}

class PanelField {
  const PanelField(
    this.label, {
    this.secret = false,
    this.multiline = false,
    this.money = false,
    this.options,
    this.validate,
  });
  final String label;
  final bool secret;
  final bool multiline;
  final bool money;
  final List<String>? options;
  final String? Function(String)? validate;
}

class PanelFormPage extends StatefulWidget {
  const PanelFormPage({
    super.key,
    required this.controller,
    required this.title,
    required this.fields,
    required this.submit,
    this.hint,
    this.glyph = AppGlyphs.edit,
    this.validate,
  });
  final PanelController controller;
  final String title;
  final String? hint;
  final Glyph glyph;
  final List<PanelField> fields;
  final String? Function(List<String>)? validate;
  final Future<Object?> Function(List<String>) submit;
  @override
  State<PanelFormPage> createState() => _PanelFormPageState();
}

class _PanelFormPageState extends State<PanelFormPage> {
  final _form = GlobalKey<FormState>();
  late final List<TextEditingController> _inputs;
  late final PanelSession? _session;
  bool _busy = false;
  Object? _error;
  @override
  void initState() {
    super.initState();
    _session = widget.controller.session;
    _inputs = [
      for (final field in widget.fields)
        TextEditingController(text: field.options?.firstOrNull ?? ''),
    ];
  }

  @override
  void dispose() {
    for (final input in _inputs) {
      input.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    final values = _inputs.map((input) => input.text).toList();
    final error = widget.validate?.call(values);
    if (error != null) {
      setState(() => _error = PanelFailure('validation', message: error));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (!identical(_session, widget.controller.session)) {
        throw const PanelFailure('sessionChanged');
      }
      final result = await widget.submit(values);
      if (mounted) {
        setState(() => _busy = false);
        Navigator.of(context).pop(result ?? true);
      }
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: PrismAccountScaffold(
      title: widget.title,
      body: Form(
        key: _form,
        child: PanelContent(
          maxWidth: 680,
          children: [
            PrismAccountCard(
              spectral: true,
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: PrismAccountIcon(widget.glyph),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    widget.title,
                    style: AppTextStyle.title1.of(context, emphasized: true),
                  ),
                  const SizedBox(height: 24),
                  if (widget.hint != null) ...[
                    Text(widget.hint!),
                    const SizedBox(height: 20),
                  ],
                  for (var i = 0; i < widget.fields.length; i++) ...[
                    if (widget.fields[i].options case final options?)
                      DropdownButtonFormField<String>(
                        initialValue: options.firstOrNull,
                        decoration: InputDecoration(
                          labelText: widget.fields[i].label,
                        ),
                        items: [
                          for (final option in options)
                            DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            ),
                        ],
                        onChanged: _busy
                            ? null
                            : (value) => _inputs[i].text = value ?? '',
                        validator: (value) => value == null || value.isEmpty
                            ? context.appLocalizations.v2Required
                            : null,
                      )
                    else
                      TextFormField(
                        controller: _inputs[i],
                        enabled: !_busy,
                        obscureText: widget.fields[i].secret,
                        autocorrect: !widget.fields[i].secret,
                        enableSuggestions: !widget.fields[i].secret,
                        maxLines: widget.fields[i].multiline ? null : 1,
                        minLines: widget.fields[i].multiline ? 4 : 1,
                        keyboardType: widget.fields[i].money
                            ? const TextInputType.numberWithOptions(
                                decimal: true,
                              )
                            : null,
                        decoration: InputDecoration(
                          labelText: widget.fields[i].label,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? context.appLocalizations.v2Required
                            : widget.fields[i].validate?.call(value),
                      ),
                    const SizedBox(height: 20),
                  ],
                  if (_error != null) ...[
                    Text(
                      panelError(context, _error!),
                      style: TextStyle(color: context.colorScheme.error),
                    ),
                    const SizedBox(height: 16),
                  ],
                  FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: Text(
                      _busy
                          ? context.appLocalizations.loading
                          : context.appLocalizations.confirm,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<T?> panelPush<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));
String panelDate(dynamic seconds) {
  final value = numberOf(seconds);
  return value <= 0
      ? '—'
      : DateTime.fromMillisecondsSinceEpoch(
          value * 1000,
        ).toLocal().toString().split('.').first;
}

String panelTraffic(dynamic bytes) =>
    '${(numberOf(bytes) / 1073741824).toStringAsFixed(3)} GB';
