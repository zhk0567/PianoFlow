import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../piano_flow_log.dart';
import 'visual_world.dart';

class VisualWorldController extends Notifier<VisualWorldId> {
  static const prefsKey = 'ui_visual_world_id';
  static const _legacyShellPrefsKey = 'ui_shell_layout_id';
  static const _legacyShellMigrateKey = 'ui_shell_migrated_d01_to_vinyl';

  @override
  VisualWorldId build() {
    Future.microtask(_restore);
    // Product lock: Echo cream only (D03 structure + classic tokens).
    return VisualWorldId.echoRefine;
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      // Drop multi-structure shell prefs — only one structure ships now.
      await prefs.remove(_legacyShellPrefsKey);
      await prefs.remove(_legacyShellMigrateKey);

      final raw = prefs.getString(prefsKey);
      if (raw != null &&
          raw.isNotEmpty &&
          raw != VisualWorldId.echoRefine.name) {
        pianoFlowLog(
          'VisualWorld',
          'forcing echoRefine (was $raw); multi-structure worlds retired',
        );
      }
      await select(VisualWorldId.echoRefine);
    } catch (e, st) {
      pianoFlowLog('VisualWorld', 'restore failed: $e\n$st');
      VisualWorldBridge.setWorld(VisualWorldId.echoRefine);
      state = VisualWorldId.echoRefine;
    }
  }

  Future<void> select(VisualWorldId id) async {
    VisualWorldBridge.setWorld(id);
    state = id;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(prefsKey, id.storageKey);
    } catch (e, st) {
      pianoFlowLog('VisualWorld', 'persist failed: $e\n$st');
    }
  }
}

final visualWorldProvider =
    NotifierProvider<VisualWorldController, VisualWorldId>(
  VisualWorldController.new,
);
