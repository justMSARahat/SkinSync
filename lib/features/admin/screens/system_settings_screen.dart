
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SystemSettingsScreen extends StatefulWidget {
  const SystemSettingsScreen({super.key});

  @override
  State<SystemSettingsScreen> createState() =>
      _SystemSettingsScreenState();
}

class _SystemSettingsScreenState
    extends State<SystemSettingsScreen> {
  static const cream = Color(0xFFE8D8C6);
  static const forest = Color(0xFF2D4A3E);
  static const paper = Color(0xFFFAF8F4);
  static const sage = Color(0xFF78917C);
  static const muted = Color(0xFF886F6D);

  final db = Supabase.instance.client;

  List<Map<String, dynamic>> settings = [];

  bool loading = true;
  bool authorized = false;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }

    try {
      final admin = await db.rpc('skinsync_is_admin');

      if (admin != true) {
        if (!mounted) return;
        setState(() {
          authorized = false;
          settings = [];
          loading = false;
        });
        return;
      }

      final rows = await db
          .from('app_settings')
          .select('setting_key,setting_value,updated_at')
          .order('setting_key');

      if (!mounted) return;
      setState(() {
        authorized = true;
        settings = List<Map<String, dynamic>>.from(rows);
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  void notify(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  String readableValue(dynamic value) {
    try {
      const encoder = JsonEncoder.withIndent('  ');
      return encoder.convert(value);
    } catch (_) {
      return value.toString();
    }
  }

  Future<void> editSetting([
    Map<String, dynamic>? existing,
  ]) async {
    final keyController = TextEditingController(
      text: (existing?['setting_key'] ?? '').toString(),
    );

    final valueController = TextEditingController(
      text: existing == null
          ? 'true'
          : readableValue(existing['setting_value']),
    );

    bool saving = false;

    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, updateDialog) {
            return AlertDialog(
              backgroundColor: paper,
              title: Text(
                existing == null
                    ? 'New system setting'
                    : 'Edit system setting',
              ),
              content: SizedBox(
                width: 430,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        controller: keyController,
                        readOnly: existing != null,
                        decoration: const InputDecoration(
                          labelText: 'Setting key',
                          hintText: 'example_setting',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 15),
                      TextField(
                        controller: valueController,
                        minLines: 3,
                        maxLines: 9,
                        decoration: const InputDecoration(
                          labelText: 'JSON value',
                          hintText: 'true, 10, "text", or {"x": 1}',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Enter valid JSON. Strings require double '
                            'quotes. Changes affect only features that '
                            'are programmed to read this setting.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                    final key = keyController.text.trim();

                    if (!RegExp(
                      r'^[a-z][a-z0-9_]{1,79}$',
                    ).hasMatch(key)) {
                      notify(
                        'Use a lowercase setting key, '
                            'at least 2 characters long.',
                      );
                      return;
                    }

                    dynamic jsonValue;

                    try {
                      jsonValue = jsonDecode(
                        valueController.text,
                      );

                      if (jsonValue == null) {
                        throw const FormatException(
                          'JSON null is not supported.',
                        );
                      }
                    } catch (_) {
                      notify('Enter a valid non-null JSON value.');
                      return;
                    }

                    updateDialog(() => saving = true);

                    try {
                      await db.from('app_settings').upsert({
                        'setting_key': key,
                        'setting_value': jsonValue,
                        'updated_at': DateTime.now()
                            .toUtc()
                            .toIso8601String(),
                      }, onConflict: 'setting_key');

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, true);
                      }
                    } catch (e) {
                      notify('Could not save setting: $e');

                      if (dialogContext.mounted) {
                        updateDialog(() => saving = false);
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: forest,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(saving ? 'Saving...' : 'Save'),
                ),
              ],
            );
          },
        );
      },
    );

    keyController.dispose();
    valueController.dispose();

    if (saved == true && mounted) {
      await load();
    }
  }

  Future<void> deleteSetting(
      Map<String, dynamic> item,
      ) async {
    final key = item['setting_key'].toString();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete setting?'),
        content: Text(
          'Delete "$key"? Features that depend on '
              'this setting may revert to default behavior.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await db
          .from('app_settings')
          .delete()
          .eq('setting_key', key);

      notify('Setting deleted.');
      await load();
    } catch (e) {
      notify('Could not delete setting: $e');
    }
  }

  Widget settingCard(Map<String, dynamic> item) {
    final key = item['setting_key'].toString();
    final value = readableValue(item['setting_value']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: paper,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.tune_outlined,
                color: sage,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  key,
                  style: const TextStyle(
                    color: forest,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Edit',
                onPressed: () => editSetting(item),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete',
                onPressed: () => deleteSetting(item),
                icon: const Icon(
                  Icons.delete_outline,
                  color: muted,
                ),
              ),
            ],
          ),
          const Divider(),
          SelectableText(
            value,
            style: const TextStyle(
              color: muted,
              height: 1.5,
              fontFamily: 'monospace',
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text('System Settings'),
        centerTitle: true,
        foregroundColor: forest,
        backgroundColor: cream,
        actions: [
          IconButton(
            onPressed: load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: authorized
          ? FloatingActionButton.extended(
        onPressed: () => editSetting(),
        backgroundColor: forest,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Setting'),
      )
          : null,
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            error!,
            textAlign: TextAlign.center,
          ),
        ),
      )
          : !authorized
          ? const Center(
        child: Text('Administrator access required.'),
      )
          : RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            22, 22, 22, 110,
          ),
          children: [
            const Text(
              'SKINSYNC / SYSTEM CONFIGURATION',
              style: TextStyle(
                color: sage,
                letterSpacing: 1.1,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Configure your\nskin studio.',
              style: TextStyle(
                fontSize: 38,
                color: forest,
                height: 1.14,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Manage application configuration '
                  'values stored in Supabase.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(17),
              decoration: BoxDecoration(
                color: paper,
                borderRadius:
                BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    color: sage,
                  ),
                  SizedBox(width: 13),
                  Expanded(
                    child: Text(
                      'Settings stored here do not '
                          'automatically change app behavior. '
                          'Only configured consumers use them. '
                          'Never store passwords or API keys.',
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              '${settings.length} saved settings',
              style: const TextStyle(
                color: forest,
                fontWeight: FontWeight.w600,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 15),
            if (settings.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: paper,
                  borderRadius:
                  BorderRadius.circular(18),
                ),
                child: const Center(
                  child: Text(
                    'No settings configured yet.',
                  ),
                ),
              )
            else
              ...settings.map(settingCard),
          ],
        ),
      ),
    );
  }
}
