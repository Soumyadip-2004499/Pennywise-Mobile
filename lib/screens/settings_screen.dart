import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../constants/default_data.dart';
import '../models/models.dart';
import '../services/supabase_service.dart';
import '../state/app_state.dart';
import '../theme/liquid_glass.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _checkingCloud = false;
  bool _syncingCloud = false;
  ({bool connected, String message})? _cloudStatus;
  bool _showSql = false;
  final _welcomeNameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    _welcomeNameCtrl.text =
        state.currentUser?.welcomeName ?? state.settings.userName;
    _testCloudConnection();
  }

  @override
  void dispose() {
    _welcomeNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _testCloudConnection() async {
    setState(() => _checkingCloud = true);
    final res = await context.read<AppState>().supabaseService.checkConnection();
    if (!mounted) return;
    setState(() {
      _cloudStatus = res;
      _checkingCloud = false;
    });
  }

  Future<void> _forceSync() async {
    final state = context.read<AppState>();
    setState(() => _syncingCloud = true);
    final res = await state.forceSyncToSupabase();
    if (!mounted) return;
    setState(() => _syncingCloud = false);
    state.onToast?.call(res.message, isError: !res.success);
    if (res.success) {
      await _testCloudConnection();
    } else {
      setState(() => _showSql = true);
    }
  }

  void _editSupabaseCredentials(AppState state) {
    final urlCtrl = TextEditingController(text: state.supabaseService.supabaseUrl);
    final keyCtrl = TextEditingController(text: state.supabaseService.supabaseAnonKey);

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text(
          'Supabase Project Credentials',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              decoration: liquidInputDecoration(context, hint: 'https://xxxx.supabase.co')
                  .copyWith(labelText: 'Project URL'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: keyCtrl,
              decoration: liquidInputDecoration(context, hint: 'sb_publishable_...')
                  .copyWith(labelText: 'Publishable / Anon Key'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: PennyColors.emeraldDark),
            onPressed: () async {
              final nav = Navigator.of(ctx);
              final res = await state.updateSupabaseCredentials(
                urlCtrl.text,
                keyCtrl.text,
              );
              if (!mounted) return;
              setState(() => _cloudStatus = res);
              nav.pop();
              state.onToast?.call(res.message, isError: !res.connected);
            },
            child: const Text('Save & Connect'),
          ),
        ],
      ),
    );
  }

  Future<void> _restoreJsonBackup(AppState state) async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    final rawJson = utf8.decode(bytes);
    if (rawJson.trim().isNotEmpty) {
      state.importBackupJson(rawJson);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final user = state.currentUser;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        14,
        14,
        14,
        MediaQuery.paddingOf(context).bottom + 108,
      ),
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      children: [
        // 0. Active Account & Log Out Card
        if (user != null) ...[
          LiquidGlassCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          colors: [PennyColors.emeraldDark, PennyColors.teal],
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        user.initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.fullName,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: isDark ? Colors.white : PennyColors.lightText,
                            ),
                          ),
                          Text(
                            '@${user.username} • Welcome: "${user.welcomeName}"',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: PennyColors.emerald,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PennyColors.rose,
                    side: BorderSide(color: PennyColors.rose.withValues(alpha: 0.45)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                  onPressed: state.logout,
                  icon: const Icon(Icons.logout_rounded, size: 17),
                  label: const Text(
                    'Log Out / Switch Account',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // 1. Supabase Cloud Database Card
        LiquidGlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      gradient: const LinearGradient(
                        colors: [PennyColors.emerald, PennyColors.teal],
                      ),
                    ),
                    child: const Icon(Icons.storage_rounded,
                        color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Supabase Cloud Database',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w900,
                            color: isDark ? Colors.white : PennyColors.lightText,
                          ),
                        ),
                        Text(
                          state.supabaseService.supabaseUrl,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: PennyColors.emerald,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _editSupabaseCredentials(state),
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    tooltip: 'Update Supabase URL/Key',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: ((_cloudStatus?.connected ?? false)
                          ? PennyColors.emerald
                          : PennyColors.amber)
                      .withValues(alpha: 0.10),
                  border: Border.all(
                    color: ((_cloudStatus?.connected ?? false)
                            ? PennyColors.emerald
                            : PennyColors.amber)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          (_cloudStatus?.connected ?? false)
                              ? Icons.check_circle_rounded
                              : Icons.warning_amber_rounded,
                          size: 16,
                          color: (_cloudStatus?.connected ?? false)
                              ? PennyColors.emerald
                              : PennyColors.amber,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            (_cloudStatus?.connected ?? false)
                                ? 'Auto-Sync Active'
                                : (state.hasPendingSync
                                    ? 'Queued Offline — Auto-Syncs When Online'
                                    : 'Cloud Sync Setup Notice'),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _cloudStatus?.message ?? 'Validating Supabase connection...',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: PennyColors.slateMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () => setState(() => _showSql = !_showSql),
                      child: Text(
                        _showSql
                            ? 'Hide SQL Setup Instructions'
                            : 'View SQL Schema for Supabase',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: PennyColors.emerald,
                          fontWeight: FontWeight.w800,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_showSql) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'PASTE IN SUPABASE SQL EDITOR',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(
                                  const ClipboardData(text: pennywiseSqlSchema));
                              state.onToast?.call('SQL Schema copied!');
                            },
                            icon: const Icon(Icons.copy_rounded,
                                size: 14, color: PennyColors.emerald),
                            label: const Text('Copy SQL',
                                style: TextStyle(
                                    color: PennyColors.emerald, fontSize: 11)),
                          ),
                        ],
                      ),
                      SizedBox(
                        height: 160,
                        child: SingleChildScrollView(
                          child: SelectableText(
                            pennywiseSqlSchema,
                            style: const TextStyle(
                              color: Color(0xFF6EE7B7),
                              fontFamily: 'monospace',
                              fontSize: 10.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _checkingCloud ? null : _testCloudConnection,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: Text(_checkingCloud ? 'Checking...' : 'Test'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: PennyColors.emeraldDark,
                      ),
                      onPressed: _syncingCloud ? null : _forceSync,
                      icon: const Icon(Icons.cloud_upload_rounded, size: 16),
                      label: Text(_syncingCloud ? 'Syncing...' : 'Sync Data Now'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Profile & Regional Defaults
        LiquidGlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Profile & Regional Defaults',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : PennyColors.lightText,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _welcomeNameCtrl,
                decoration: liquidInputDecoration(
                  context,
                  hint: 'Soumyadip Chattopadhyay',
                ).copyWith(
                  labelText: 'Name Shown in Welcome Screen',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.check_rounded, color: PennyColors.emerald),
                    onPressed: () {
                      final trimmed = _welcomeNameCtrl.text.trim();
                      if (trimmed.isNotEmpty) {
                        state.updateSettings(
                            state.settings.copyWith(userName: trimmed));
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: state.settings.currency,
                decoration: liquidInputDecoration(context, hint: 'Currency')
                    .copyWith(labelText: 'Primary Currency'),
                items: supportedCurrencies
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.code,
                        child: Text(
                          '${c.code} (${c.symbol}) - ${c.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (code) {
                  if (code == null) return;
                  final found = supportedCurrencies.firstWhere((c) => c.code == code);
                  state.updateSettings(
                    state.settings.copyWith(
                      currency: found.code,
                      currencySymbol: found.symbol,
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: state.settings.dateFormat,
                      decoration: liquidInputDecoration(context, hint: 'Date')
                          .copyWith(labelText: 'Date Format'),
                      items: const [
                        DropdownMenuItem(
                          value: 'dd/MM/yyyy',
                          child: Text('DD/MM/YYYY',
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        DropdownMenuItem(
                          value: 'MM/dd/yyyy',
                          child: Text('MM/DD/YYYY',
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        DropdownMenuItem(
                          value: 'yyyy-MM-dd',
                          child: Text('YYYY-MM-DD',
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          state.updateSettings(
                              state.settings.copyWith(dateFormat: v));
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: state.settings.weekStart,
                      decoration: liquidInputDecoration(context, hint: 'Week')
                          .copyWith(labelText: 'Week Starts'),
                      items: const [
                        DropdownMenuItem(
                          value: 'monday',
                          child: Text('Monday',
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        DropdownMenuItem(
                          value: 'sunday',
                          child: Text('Sunday',
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) {
                          state.updateSettings(
                              state.settings.copyWith(weekStart: v));
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 3. Appearance Theme
        LiquidGlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Interface Theme',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : PennyColors.lightText,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _ThemeOpt(
                    label: 'Light',
                    icon: Icons.wb_sunny_rounded,
                    selected: state.settings.theme == ThemePreference.light,
                    onTapOrigin: (origin) => state.setThemePreference(
                      ThemePreference.light,
                      context,
                      tapOrigin: origin,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _ThemeOpt(
                    label: 'Dark',
                    icon: Icons.nightlight_round,
                    selected: state.settings.theme == ThemePreference.dark,
                    onTapOrigin: (origin) => state.setThemePreference(
                      ThemePreference.dark,
                      context,
                      tapOrigin: origin,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _ThemeOpt(
                    label: 'System',
                    icon: Icons.phonelink_setup_rounded,
                    selected: state.settings.theme == ThemePreference.system,
                    onTapOrigin: (origin) => state.setThemePreference(
                      ThemePreference.system,
                      context,
                      tapOrigin: origin,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4. Backup & Reset Actions
        LiquidGlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Data Management & Backup',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : PennyColors.lightText,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: state.exportJsonBackupAndShare,
                      icon: const Icon(Icons.download_rounded, size: 16),
                      label: const Text('Export JSON'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _restoreJsonBackup(state),
                      icon: const Icon(Icons.upload_file_rounded, size: 16),
                      label: const Text('Restore JSON'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Reload Sample Dataset'),
                    onPressed: () => _confirmAction(
                      context,
                      title: 'Load Sample Dataset?',
                      body:
                          'Replaces current ledger with realistic 3-month sample data.',
                      confirmLabel: 'Load Sample',
                      color: PennyColors.emeraldDark,
                      onConfirm: () => state.loadDemoData(),
                    ),
                  ),
                  ActionChip(
                    label: const Text('Remove Demo Only'),
                    onPressed: state.clearDemoDataOnly,
                  ),
                  ActionChip(
                    label: const Text(
                      'Clear Account Data',
                      style: TextStyle(color: PennyColors.rose),
                    ),
                    onPressed: () => _confirmAction(
                      context,
                      title: 'Wipe Financial Data?',
                      body:
                          'Permanently deletes all transactions and budgets for this account.',
                      confirmLabel: 'Wipe Everything',
                      color: PennyColors.rose,
                      onConfirm: () => state.clearAllData(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Padding(
          padding: EdgeInsets.only(top: 6, bottom: 10),
          child: Center(
            child: Text(
              '© 2026 PennyWise. All rights reserved. Owned by Soumyadip & Kavya',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: PennyColors.emerald,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _confirmAction(
    BuildContext context, {
    required String title,
    required String body,
    required String confirmLabel,
    required Color color,
    required VoidCallback onConfirm,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: color),
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
            },
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }
}

class _ThemeOpt extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final void Function(Offset? origin) onTapOrigin;

  const _ThemeOpt({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTapOrigin,
  });

  @override
  State<_ThemeOpt> createState() => _ThemeOptState();
}

class _ThemeOptState extends State<_ThemeOpt> {
  final _key = GlobalKey();

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: BouncyTapWrapper(
        onTap: () {
          final box = _key.currentContext?.findRenderObject() as RenderBox?;
          final origin = box?.localToGlobal(box.size.center(Offset.zero));
          widget.onTapOrigin(origin);
        },
        child: AnimatedContainer(
          key: _key,
          duration: const Duration(milliseconds: 280),
          curve: kPennySpringCurve,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: widget.selected
                ? PennyColors.emerald.withValues(alpha: 0.14)
                : Colors.grey.withValues(alpha: 0.08),
            border: Border.all(
              color: widget.selected
                  ? PennyColors.emerald
                  : Colors.grey.withValues(alpha: 0.25),
              width: widget.selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                widget.icon,
                size: 20,
                color: widget.selected ? PennyColors.emerald : PennyColors.slateMuted,
              ),
              const SizedBox(height: 6),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: widget.selected ? FontWeight.w800 : FontWeight.w600,
                  color: widget.selected ? PennyColors.emerald : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
