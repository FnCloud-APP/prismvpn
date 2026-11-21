import 'dart:io';
import 'package:flutter/foundation.dart';
import 'config.dart';
import 'node_transform.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'controller.dart';
import 'models.dart';

class FlClashPanelVpn implements PanelVpn {
  final WidgetRef ref;
  final PanelConfig? Function() config;
  FlClashPanelVpn(this.ref, {required this.config});
  static const _label = 'FnCloud managed subscription';

  @override
  Future<void> importSubscription(
    String url,
    String email,
    void Function() check,
  ) async {
    check();
    final core = ref.read(coreHandlerProvider);
    final transform = objectOf(config()?.update['node_transform']);
    // Stage into a new file, so a late response cannot overwrite another session.
    final profile = await Profile.normal(label: _label, url: url)
        .copyWith(autoUpdate: false)
        .update(
          validate: (path, key) async {
            if (transform['enabled'] == true) {
              final file = File(path);
              final yaml = await compute(transformPanelYaml, (
                await file.readAsString(),
                transform,
              ));
              check();
              await file.writeAsString(yaml);
            }
            return core.validateProfile(path, key);
          },
        );
    try {
      check();
    } catch (_) {
      await (await profile.file).safeDelete();
      rethrow;
    }
    final old = ref
        .read(profilesProvider)
        .where((p) => p.label == _label)
        .toList();
    ref.read(profilesActionProvider.notifier).putProfile(profile);
    ref.read(currentProfileIdProvider.notifier).value = profile.id;
    final applied = await ref
        .read(setupActionProvider.notifier)
        .applyProfile(force: true, silence: true);
    check();
    if (!applied) throw const PanelFailure('coreApply');
    for (final previous in old) {
      check();
      await ref
          .read(profilesActionProvider.notifier)
          .deleteProfile(previous.id);
    }
  }

  @override
  Future<void> connect(void Function() check) async {
    check();
    if (!ref.read(initProvider)) throw const PanelFailure('coreNotReady');
    if (!await ref.read(setupActionProvider.notifier).setRunning(true)) {
      throw const PanelFailure('coreApply');
    }
    check();
  }

  @override
  Future<void> disconnect() async {
    if (!await ref.read(setupActionProvider.notifier).setRunning(false)) {
      throw const PanelFailure('coreApply');
    }
  }

  @override
  Future<void> clear() async {
    await disconnect();
    final profiles = ref
        .read(profilesProvider)
        .where((p) => p.label == _label)
        .toList();
    for (final profile in profiles) {
      await ref.read(profilesActionProvider.notifier).deleteProfile(profile.id);
    }
  }
}
