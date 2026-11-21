import 'dart:io';
import 'package:flutter/services.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/ui.dart';

class PrismUpdateDialog extends StatefulWidget {
  const PrismUpdateDialog({
    super.key,
    required this.release,
    required this.current,
  });
  final Map<String, dynamic> release;
  final String current;
  @override
  State<PrismUpdateDialog> createState() => _PrismUpdateDialogState();
}

class _PrismUpdateDialogState extends State<PrismUpdateDialog> {
  final _cancel = CancelToken();
  bool _busy = false;
  double? _progress;
  Object? _error;
  @override
  void dispose() {
    _cancel.cancel();
    super.dispose();
  }

  Future<void> _download() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final dio = Dio();
    Directory? folder;
    var opened = false;
    try {
      final uri = Uri.parse(widget.release['download_url'] as String);
      if (uri.scheme != 'https' || uri.userInfo.isNotEmpty) {
        throw const FormatException('HTTPS required');
      }
      final extension = Platform.isMacOS
          ? '.dmg'
          : Platform.isWindows
          ? '.exe'
          : Platform.isAndroid
          ? '.apk'
          : '.AppImage';
      folder = await (await getTemporaryDirectory()).createTemp(
        'prism_update_',
      );
      final file = File('${folder.path}/PrismVPN$extension');
      await dio.download(
        uri.toString(),
        file.path,
        cancelToken: _cancel,
        onReceiveProgress: (received, total) {
          if (mounted) {
            setState(() => _progress = total > 0 ? received / total : null);
          }
        },
      );
      if (!mounted) return;
      if (await file.length() == 0) {
        throw const FormatException('Empty package');
      }
      final expected =
          widget.release['sha256']?.toString().trim().toLowerCase() ?? '';
      if (expected.isNotEmpty &&
          (await sha256.bind(file.openRead()).first).toString() != expected) {
        throw const FormatException('SHA256 mismatch');
      }
      if (Platform.isMacOS) {
        if ((await Process.run('hdiutil', ['verify', file.path])).exitCode != 0) {
          throw const FormatException('Invalid DMG');
        }
        if (!mounted) return;
        opened = (await Process.run('open', [file.path])).exitCode == 0;
      } else if (Platform.isAndroid) {
        opened = await const MethodChannel('$packageName/app').invokeMethod<bool>(
          'installApk', {'path': file.path},
        ) ?? false;
      } else if (Platform.isWindows) {
        await Process.start(file.path, [], mode: ProcessStartMode.detached);
        opened = true;
      } else {
        throw UnsupportedError(
          'Installer integration pending for this platform',
        );
      }
      if (!opened) throw const FileSystemException('Unable to open installer');
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      dio.close();
      if (!opened && folder != null && await folder.exists()) {
        await folder.delete(recursive: true);
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.appLocalizations;
    return AlertDialog(
      title: Text(strings.discoverNewVersion),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'PrismVPN',
              style: AppTextStyle.title2.of(context, emphasized: true),
            ),
            const SizedBox(height: 16),
            Text('${widget.current} → ${widget.release['tag_name']}'),
            const SizedBox(height: 16),
            CommonCard(
              padding: const EdgeInsets.all(16),
              child: Text(widget.release['body']?.toString() ?? ''),
            ),
            if (_busy)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: LinearProgressIndicator(value: _progress),
              ),
            if (_error != null) Text('${strings.checkUpdateError}: $_error'),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: _busy ? null : _download,
          child: Text(strings.update),
        ),
      ],
    );
  }
}
