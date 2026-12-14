import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/accounts.dart';
import '../core/sync.dart';
import '../core/teacher_api.dart';
import '../core/teacher_local.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/game_button.dart';
import '../widgets/hud.dart';
import '../widgets/pop_in.dart';
import '../widgets/modals.dart';
import '../widgets/number_backdrop.dart';

/// Administrator dashboard: learner roster, summary metrics, activity feed
/// and CSV export. Works online with the NUMORA backend and fully offline
/// using the accounts and records stored on this device.
class TeacherDashboardScreen extends StatefulWidget {
  const TeacherDashboardScreen({super.key});

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> with WidgetsBindingObserver {
  Map<String, dynamic>? _dashboard; // merged (server + local)
  List<Map<String, dynamic>> _accounts = const [];
  Map<String, dynamic> _syncSummary = const {};
  bool _serverUnavailable = false;
  bool _syncBusy = false;
  String? _error;
  bool _loading = true;
  int _rangeDays = 7;
  final _search = TextEditingController();
  String _searchTerm = '';
  Timer? _debounce;
  String _difficulty = 'all';
  String _status = 'all';
  String _classFilter = 'all';
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _search.addListener(_onSearchChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
    _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) => _refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _debounce?.cancel();
    _search.removeListener(_onSearchChanged);
    _search.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _onSearchChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      setState(() => _searchTerm = _search.text.trim());
      _refresh();
    });
  }

  String _fromForDays(int days) {
    if (days <= 0) return '';
    final from = DateTime.now().subtract(Duration(days: days));
    return from.toIso8601String().substring(0, 10);
  }

  Map<String, dynamic> get _filters => {
        'from': _rangeDays > 0 ? _fromForDays(_rangeDays) : null,
        'search': _searchTerm.isEmpty ? null : _searchTerm,
        'difficulty': _difficulty == 'all' ? null : _difficulty,
        'status': _status == 'all' ? null : _status,
        'class_name': _classFilter == 'all' ? null : _classFilter,
      };

  Future<List<Map<String, dynamic>>> _loadAccounts() async {
    final raw = await Accounts.getAccounts();
    return raw.values.whereType<Map>().map((value) => Map<String, dynamic>.from(value)).toList();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final appState = context.read<AppState>();
    final localAdmin = appState.isLocalAdmin;
    final token = localAdmin ? null : appState.teacherToken;
    final accounts = await _loadAccounts();
    final syncSummary = await deviceSyncSummary();
    if (!mounted) return;
    setState(() => _accounts = accounts);

    if (token == null) {
      final local = await allLocalRecords();
      if (!mounted) return;
      final merged = mergeDashboard(null, local, _filters, accounts: accounts);
      setState(() {
        _dashboard = merged;
        _syncSummary = syncSummary;
        _serverUnavailable = true;
        _error = localAdmin ? 'Offline administrator account' : 'Not connected to the NUMORA server';
        _loading = false;
      });
      return;
    }

    try {
      final local = await allLocalRecords();
      final server = await TeacherApi.dashboard(token, _filters);
      if (!mounted) return;
      if (server['ok'] == true && server['data'] is Map) {
        final merged = mergeDashboard(Map<String, dynamic>.from(server['data'] as Map), local, _filters, accounts: accounts);
        setState(() {
          _dashboard = merged;
          _syncSummary = syncSummary;
          _serverUnavailable = false;
          _error = null;
          _loading = false;
        });
      } else if (server['unauthorized'] == true) {
        await appState.staffLogout();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your teacher session has expired. Please sign in again.')));
        }
      } else {
        final merged = mergeDashboard(null, local, _filters, accounts: accounts);
        setState(() {
          _dashboard = merged;
          _syncSummary = syncSummary;
          _serverUnavailable = true;
          _error = server['error'] as String?;
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      final local = await allLocalRecords();
      if (!mounted) return;
      setState(() {
        _dashboard = mergeDashboard(null, local, _filters, accounts: accounts);
        _syncSummary = syncSummary;
        _serverUnavailable = true;
        _error = '$e';
        _loading = false;
      });
    }
  }

  Future<void> _syncNow() async {
    if (_syncBusy) return;
    setState(() => _syncBusy = true);
    final result = await syncAllAccounts();
    if (!mounted) return;
    setState(() => _syncBusy = false);
    final message = result['offline'] == true
        ? 'You are offline. Records stay safely on this device and upload later.'
        : result['ok'] == true
            ? 'Sync finished. ${result['synced'] ?? 0} record(s) uploaded.'
            : 'Some records could not upload yet. They remain saved on this device.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    await _refresh();
  }

  String _csvCell(dynamic value) {
    final text = '${value ?? ''}'.replaceAll('"', '""');
    return '"$text"';
  }

  Future<void> _exportCsv() async {
    final appState = context.read<AppState>();
    final token = appState.isLocalAdmin ? null : appState.teacherToken;
    String? csv;
    if (token != null) {
      final result = await TeacherApi.reportCsv(token, _filters);
      if (result['ok'] == true && result['data'] is String) {
        csv = result['data'] as String;
      }
    }
    if (csv == null) {
      final local = await allLocalRecords();
      if (!mounted) return;
      final filtered = local.where((record) => matches(record, _filters)).toList();
      if (filtered.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No records match these filters yet.')));
        return;
      }
      final buffer = StringBuffer('student,username,class,activity,session,stars,score,total,correct,accuracy,level,completed,started_at,completed_at,duration_seconds,lives_remaining,sync_status\n');
      for (final record in filtered) {
        buffer
          ..write(_csvCell(record['student_name'] ?? record['username']))
          ..write(',')
          ..write(_csvCell(record['username']))
          ..write(',')
          ..write(_csvCell(record['class_name']))
          ..write(',')
          ..write(_csvCell(record['activity_title'] ?? record['activity_id']))
          ..write(',')
          ..write(_csvCell(record['session_number']))
          ..write(',')
          ..write(_csvCell(record['stars'] ?? 0))
          ..write(',')
          ..write(_csvCell(record['score'] ?? 0))
          ..write(',')
          ..write(_csvCell(record['total']))
          ..write(',')
          ..write(_csvCell(record['correct']))
          ..write(',')
          ..write(_csvCell(accuracyOf(record)))
          ..write(',')
          ..write(_csvCell(record['level']))
          ..write(',')
          ..write(_csvCell(record['completed'] == true ? 'yes' : 'no'))
          ..write(',')
          ..write(_csvCell(record['started_at']))
          ..write(',')
          ..write(_csvCell(record['completed_at'] ?? record['played_at']))
          ..write(',')
          ..write(_csvCell(record['duration_seconds']))
          ..write(',')
          ..write(_csvCell(record['lives_remaining']))
          ..write(',')
          ..write(_csvCell(record['sync_status']))
          ..write('\n');
      }
      csv = buffer.toString();
    }
    if (!mounted) return;
    final now = DateTime.now();
    final filename = 'numora-report-${now.toIso8601String().substring(0, 10)}.csv';
    await SharePlus.instance.share(ShareParams(text: csv, subject: filename));
  }

  Future<void> _addLearner() async {
    final name = TextEditingController();
    final username = TextEditingController();
    final className = TextEditingController();
    final secretCode = TextEditingController();
    String? error;
    final appState = context.read<AppState>();
    final token = appState.isLocalAdmin ? null : appState.teacherToken;
    final created = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add learner'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Learner name')),
                TextField(controller: username, autocorrect: false, textCapitalization: TextCapitalization.none, decoration: const InputDecoration(labelText: 'Username')),
                TextField(controller: className, decoration: const InputDecoration(labelText: 'Class (optional)')),
                const SizedBox(height: 8),
                TextField(controller: secretCode, obscureText: true, decoration: const InputDecoration(labelText: 'Secret code for the learner')),
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text('Used when the learner signs in. If the server is offline, the learner is saved on this device and the secret code is required.', style: TextStyle(color: NumoraUI.mutedText, fontSize: 11)),
                ),
                if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: NumoraUI.redDark, fontWeight: FontWeight.w700))),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                final cleanName = name.text.trim();
                final cleanUsername = username.text.trim().toLowerCase();
                final cleanClass = className.text.trim();
                if (!RegExp(r'^[a-z0-9._-]{3,32}$', caseSensitive: false).hasMatch(cleanUsername)) {
                  setDialogState(() => error = 'Use 3–32 letters, numbers, dots, dashes or underscores.');
                  return;
                }
                if (cleanName.isEmpty) {
                  setDialogState(() => error = 'The learner needs a name.');
                  return;
                }
                if (token == null && secretCode.text.trim().length < 4) {
                  setDialogState(() => error = 'Choose a secret code with at least 4 characters.');
                  return;
                }
                if (token != null) {
                  final result = await TeacherApi.createStudent(token, username: cleanUsername, displayName: cleanName, className: cleanClass.isEmpty ? null : cleanClass);
                  if (!context.mounted) return;
                  if (result['ok'] == true) {
                    Navigator.pop(context, true);
                    return;
                  }
                  final message = result['error'] as String? ?? 'Could not add learner.';
                  if (result['offline'] != true) {
                    setDialogState(() => error = message);
                    return;
                  }
                }
                if (secretCode.text.trim().length < 4) {
                  setDialogState(() => error = 'Offline: choose a secret code with at least 4 characters.');
                  return;
                }
                final localResult = await Accounts.createAccount(
                  name: cleanName,
                  username: cleanUsername,
                  avatar: '🦊',
                  secretCode: secretCode.text.trim(),
                );
                if (localResult.ok) {
                  if (cleanClass.isNotEmpty) {
                    await Accounts.upsertServerAccount(username: cleanUsername, className: cleanClass);
                  }
                  if (context.mounted) Navigator.pop(context, true);
                } else {
                  setDialogState(() => error = localResult.error ?? 'Could not add learner.');
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    username.dispose();
    className.dispose();
    secretCode.dispose();
    if (created == true && mounted) {
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Learner added.')));
    }
  }

  Future<void> _signOut() async {
    final confirmed = await ConfirmModal.show(
      context,
      title: 'Sign out?',
      message: 'You can sign back in any time.',
      cancelLabel: 'Stay',
      confirmLabel: 'Sign Out',
      confirmColor: NumoraUI.red,
    );
    if (!confirmed) return;
    await context.read<AppState>().staffLogout();
  }

  String _pct(dynamic correct, dynamic total) {
    final c = num.tryParse('$correct') ?? 0;
    final t = num.tryParse('$total') ?? 0;
    if (t <= 0) return '—';
    return '${((c * 1000) / t / 10).round()}%';
  }

  String _accuracyOf(Map<String, dynamic> session) => _pct(session['correct'], session['total']);

  String _duration(dynamic seconds) {
    final total = int.tryParse('$seconds') ?? 0;
    if (total <= 0) return '—';
    final minutes = total ~/ 60;
    if (minutes < 1) return '${total}s';
    if (minutes < 60) return '${minutes}m';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return rest == 0 ? '${hours}h' : '${hours}h ${rest}m';
  }

  String _statusText(bool localAdmin) {
    final pending = (_syncSummary['pending'] as int?) ?? 0;
    if (_syncBusy) return 'Syncing…';
    if (localAdmin) return 'Offline admin';
    if (pending > 0) return 'Pending sync';
    if (!_serverUnavailable) return 'Online';
    return 'Offline';
  }

  Color _statusColor(bool localAdmin) {
    final pending = (_syncSummary['pending'] as int?) ?? 0;
    if (_syncBusy) return NumoraUI.blue;
    if (localAdmin || _serverUnavailable || pending > 0) return NumoraUI.orange;
    return NumoraUI.green;
  }

  String _lastSyncLabel() {
    final raw = _syncSummary['lastSyncedAt'];
    if (raw is! String || raw.isEmpty) return 'Never';
    final date = DateTime.tryParse(raw);
    if (date == null) return raw.length >= 10 ? raw.substring(0, 10) : raw;
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final teacherName = '${appState.teacher?['name'] ?? 'Teacher'}';
    final localAdmin = appState.isLocalAdmin;
    final dashboard = _dashboard;
    final summary = Map<String, dynamic>.from(dashboard?['summary'] as Map? ?? const {});
    final students = (dashboard?['students'] as List?) ?? const [];
    final recent = (dashboard?['recent_sessions'] as List?) ?? const [];
    final classes = (dashboard?['classes'] as List?) ?? const [];
    final pending = (summary['local_pending'] as int?) ?? (_syncSummary['pending'] as int?) ?? 0;
    final failed = (summary['local_failed'] as int?) ?? (_syncSummary['failed'] as int?) ?? 0;
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 760 ? 4 : 2;
    final tileRatio = width >= 760 ? 2.4 : 2.0;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: NumberBackdrop(variant: 'scene')),
          SafeArea(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  Row(
                    children: [
                      const Text('🧑‍🏫', style: TextStyle(fontSize: 30)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('NUMORA · ADMINISTRATOR', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, letterSpacing: 1.4, fontSize: 10)),
                            Text(teacherName, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                            Wrap(
                              spacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                _statusChip(_statusText(localAdmin), _statusColor(localAdmin)),
                                Text(
                                  localAdmin ? 'Local account · records stay on this device' : 'Last sync: ${_lastSyncLabel()}',
                                  style: const TextStyle(color: NumoraUI.mutedText, fontSize: 10, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      TextButton(onPressed: _signOut, child: const Text('Sign out', style: TextStyle(color: NumoraUI.redDark, fontWeight: FontWeight.w800))),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_serverUnavailable)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFFFCC80))),
                      child: Text(
                        localAdmin
                            ? 'Offline administrator — showing every learner account and session saved on this device. Connect to a server to upload pending records.'
                            : 'Showing records saved on this device. ${_error ?? ''}',
                        style: const TextStyle(color: Color(0xFF8A4B00), fontWeight: FontWeight.w700, fontSize: NumoraType.tiny),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (final entry in const [(7, '7 days'), (30, '30 days'), (0, 'All time')])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(entry.$2),
                            selected: _rangeDays == entry.$1,
                            onSelected: (_) {
                              setState(() => _rangeDays = entry.$1);
                              _refresh();
                            },
                          ),
                        ),
                      const Spacer(),
                      FloatingActionButton.small(heroTag: 'addLearner', onPressed: _addLearner, backgroundColor: NumoraUI.green, child: const Icon(Icons.person_add_alt_1, color: Colors.white)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      hintText: 'Search learners or usernames',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: NumoraUI.cardBorder)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _filterChip('Difficulty', _difficulty, const ['all', 'easy', 'medium', 'hard'], (v) => setState(() => _difficulty = v)),
                      _filterChip('Status', _status, const ['all', 'completed', 'unfinished'], (v) => setState(() => _status = v)),
                      if (classes.isNotEmpty)
                        _filterChip('Class', _classFilter, ['all', ...classes.map((c) => '${c['class_name']}')], (v) => setState(() => _classFilter = v)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_loading)
                    const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator()))
                  else ...[
                    PopIn(
                      delay: const Duration(milliseconds: 150),
                      child: GridView.count(
                        crossAxisCount: columns,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: tileRatio,
                        children: [
                          _summaryTile('Registered learners', '${summary['registered_players'] ?? summary['student_count'] ?? summary['total_students'] ?? _accounts.length}'),
                          _summaryTile('Active players', '${summary['active_players'] ?? summary['active_students'] ?? 0}'),
                          _summaryTile('Completed sessions', '${summary['completed_sessions'] ?? 0}'),
                          _summaryTile('Unfinished sessions', '${summary['unfinished_sessions'] ?? 0}'),
                          _summaryTile('Questions correct', '${summary['questions_correct'] ?? 0}/${summary['questions_attempted'] ?? 0}'),
                          _summaryTile('Incorrect answers', '${summary['questions_incorrect'] ?? 0}'),
                          _summaryTile('Average accuracy', summary['avg_accuracy'] == null ? '—' : '${summary['avg_accuracy']}%'),
                          _summaryTile('Total time', _duration(summary['duration_seconds'])),
                          _summaryTile('Activities completed', '${summary['activities_completed'] ?? 0}'),
                          _summaryTile('Stars earned', '${summary['total_stars'] ?? 0}'),
                          _summaryTile('Pending upload', '$pending'),
                          _summaryTile('Failed uploads', '$failed'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _syncBusy ? 'Uploading saved sessions…' : 'Saved on this device: $pending · Synced: ${_syncSummary['synced'] ?? summary['synced_records'] ?? 0}',
                            style: const TextStyle(color: NumoraUI.mutedText, fontSize: 11, fontWeight: FontWeight.w700),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _syncBusy ? null : _syncNow,
                          icon: const Icon(Icons.sync, size: 18),
                          label: const Text('Sync now'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('Learners', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                    const SizedBox(height: 6),
                    if (students.isEmpty) const Text('No learners match these filters.', style: TextStyle(color: NumoraUI.mutedText)),
                    for (final student in students)
                      _LearnerTile(
                        student: Map<String, dynamic>.from(student as Map),
                        onTap: () {
                          final id = student['id'];
                          final localOnly = student['local_only'] == true;
                          Navigator.pushNamed(context, NumoraRoutes.teacherStudent, arguments: {
                            'studentId': localOnly ? null : (id is int ? id : int.tryParse('$id')),
                            'username': '${student['username'] ?? ''}',
                            'localOnly': localOnly,
                          });
                        },
                      ),
                    const SizedBox(height: 14),
                    const Text('Recent activity', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                    const SizedBox(height: 6),
                    if (recent.isEmpty) const Text('No sessions yet.', style: TextStyle(color: NumoraUI.mutedText)),
                    for (final raw in recent.take(15))
                      _RecentSessionTile(session: Map<String, dynamic>.from(raw as Map), accuracy: _accuracyOf(Map<String, dynamic>.from(raw))),
                    const SizedBox(height: 14),
                    GameButton(
                      label: 'Export CSV',
                      icon: const Icon(Icons.download, color: Colors.white),
                      onPressed: _exportCsv,
                      color: NumoraUI.blue,
                      darkColor: NumoraUI.blueDark,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withValues(alpha: 0.45))),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800)),
    );
  }

  Widget _filterChip(String label, String value, List<String> options, ValueChanged<String> onChanged) {
    return DropdownButton<String>(
      value: options.contains(value) ? value : options.first,
      items: [for (final option in options) DropdownMenuItem(value: option, child: Text('$label: $option'))],
      onChanged: (v) {
        if (v != null) onChanged(v);
        _refresh();
      },
    );
  }

  Widget _summaryTile(String label, String value) {
    return NumoraCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body), maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(label, style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w700, fontSize: 10)),
        ],
      ),
    );
  }
}

class _LearnerTile extends StatelessWidget {
  const _LearnerTile({required this.student, required this.onTap});
  final Map<String, dynamic> student;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final localOnly = student['local_only'] == true;
    final displayName = '${student['display_name'] ?? student['username'] ?? 'Learner'}';
    final username = '${student['username'] ?? ''}';
    final className = student['class_name'];
    final avg = student['avg_accuracy'];
    final sessions = student['session_count'] ?? 0;
    final pending = int.tryParse('${student['local_pending'] ?? 0}') ?? 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: 2,
        shadowColor: const Color(0x2912406F),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: NumoraUI.cardBorder, width: 2)),
            child: Row(
              children: [
                NumoraAvatar(avatarId: '${student['avatar'] ?? '🦊'}', size: 48),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: Text(displayName, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis)),
                          if (localOnly) ...[const SizedBox(width: 6), _badge('This device', const Color(0xFFFFF3E0), const Color(0xFF8A4B00))],
                          if (pending > 0) ...[const SizedBox(width: 6), _badge('$pending to sync', const Color(0xFFE3F2FD), NumoraUI.blueDark)],
                          if (student['active'] == 0) ...[const SizedBox(width: 6), _badge('Inactive', const Color(0xFFF1F4F7), NumoraUI.mutedText)],
                        ],
                      ),
                      Text('@$username${className != null && '$className'.trim().isNotEmpty ? ' · $className' : ''}${student['id'] != null && student['id'] is int ? ' · #${student['id']}' : ''}', style: const TextStyle(color: NumoraUI.mutedText, fontSize: 11, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text('$sessions sessions · ${avg == null ? '—' : '$avg'}% avg · ${student['completed_sessions'] ?? 0} completed', style: const TextStyle(color: NumoraUI.softText, fontSize: 11, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: NumoraUI.blueDark),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 9, fontWeight: FontWeight.w800)),
    );
  }
}

class _RecentSessionTile extends StatelessWidget {
  const _RecentSessionTile({required this.session, required this.accuracy});
  final Map<String, dynamic> session;
  final String accuracy;

  @override
  Widget build(BuildContext context) {
    final completed = session['completed'] != false;
    final date = '${session['played_at'] ?? session['completed_at'] ?? ''}';
    final day = date.length >= 10 ? date.substring(0, 10) : '—';
    final lives = session['lives_remaining'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: NumoraUI.cardBorder)),
        child: Row(
          children: [
            Text(completed ? '✅' : '🕓', style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${session['activity_title'] ?? session['activity_id'] ?? 'Activity'} — ${session['display_name'] ?? session['username'] ?? ''}', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('$day · ⭐ ${session['stars'] ?? 0} · $accuracy${lives == null ? '' : ' · ❤️ $lives'}${completed ? '' : ' · unfinished'}', style: const TextStyle(color: NumoraUI.mutedText, fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            if (session['source'] == 'local') const Text('device', style: TextStyle(color: NumoraUI.mutedText, fontSize: 10, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}
