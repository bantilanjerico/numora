import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/accounts.dart';
import '../core/catalog.dart';
import '../core/sync.dart';
import '../core/teacher_api.dart';
import '../core/teacher_local.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/modals.dart';

/// One learner: stats, eight-session progress, activity history, edit and
/// manage actions (rename, class, deactivate, delete, reset link).
class TeacherStudentScreen extends StatefulWidget {
  const TeacherStudentScreen({super.key});

  @override
  State<TeacherStudentScreen> createState() => _TeacherStudentScreenState();
}

class _TeacherStudentScreenState extends State<TeacherStudentScreen> {
  Map<String, dynamic>? _detail;
  bool _serverUnavailable = false;
  bool _loading = true;
  bool _editing = false;
  final _displayName = TextEditingController();
  final _className = TextEditingController();

  int? get _studentId {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! Map) return null;
    final id = args['studentId'];
    if (id is int) return id;
    return int.tryParse('$id');
  }

  String get _username {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is! Map) return '';
    return '${args['username'] ?? ''}';
  }

  bool get _localOnly {
    final args = ModalRoute.of(context)?.settings.arguments;
    return args is Map && args['localOnly'] == true;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  @override
  void dispose() {
    _displayName.dispose();
    _className.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>?> _localAccount() async {
    final accounts = await Accounts.getAccounts();
    final key = _username.trim().toLowerCase();
    final value = accounts[key];
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  Future<void> _refresh() async {
    final appState = context.read<AppState>();
    final token = appState.isLocalAdmin ? null : appState.teacherToken;
    final local = await allLocalRecords();
    final mine = local.where((r) => '${r['username'] ?? ''}'.toLowerCase() == _username.toLowerCase()).toList();
    final account = await _localAccount();

    if (_localOnly || _studentId == null || token == null) {
      final merged = mergeStudentDetail(null, mine, _username, const {}, account: account);
      if (!mounted) return;
      setState(() {
        _detail = merged;
        _serverUnavailable = true;
        _loading = false;
      });
      _syncEditFields();
      return;
    }

    try {
      final result = await TeacherApi.student(token, _studentId!);
      if (!mounted) return;
      if (result['ok'] == true && result['data'] is Map) {
        final merged = mergeStudentDetail(Map<String, dynamic>.from(result['data'] as Map), mine, _username, const {}, account: account);
        setState(() {
          _detail = merged;
          _serverUnavailable = false;
          _loading = false;
        });
      } else {
        final merged = mergeStudentDetail(null, mine, _username, const {}, account: account);
        setState(() {
          _detail = merged;
          _serverUnavailable = true;
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _detail = mergeStudentDetail(null, mine, _username, const {}, account: account);
        _serverUnavailable = true;
        _loading = false;
      });
    }
    _syncEditFields();
  }

  void _syncEditFields() {
    final student = _detail?['student'];
    if (student is Map) {
      _displayName.text = '${student['display_name'] ?? ''}';
      _className.text = '${student['class_name'] ?? ''}';
    }
  }

  Future<void> _saveDetails() async {
    final appState = context.read<AppState>();
    final token = appState.isLocalAdmin ? null : appState.teacherToken;
    final id = _studentId;
    final display = _displayName.text.trim();
    final className = _className.text.trim();
    if (token == null || id == null) {
      final updated = await Accounts.upsertServerAccount(
        username: _username,
        name: display.isEmpty ? null : display,
        className: className,
      );
      if (!mounted) return;
      if (updated != null) {
        setState(() => _editing = false);
        await _refresh();
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Learner updated on this device.')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not update this learner.')));
      }
      return;
    }
    final result = await TeacherApi.updateStudent(token, id, {
      'display_name': display,
      'class_name': className,
    });
    if (!mounted) return;
    if (result['ok'] == true) {
      await Accounts.upsertServerAccount(username: _username, name: display, className: className);
      if (!mounted) return;
      setState(() => _editing = false);
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Learner updated.')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['error'] as String? ?? 'Could not update.')));
    }
  }

  Future<void> _toggleActive() async {
    final appState = context.read<AppState>();
    final token = appState.teacherToken;
    final id = _studentId;
    final student = _detail?['student'] as Map?;
    if (token == null || id == null || student == null) return;
    final active = student['active'] == 0 ? 1 : 0;
    final confirmed = await ConfirmModal.show(
      context,
      title: active == 1 ? 'Reactivate learner?' : 'Deactivate learner?',
      message: active == 1 ? 'The learner will be able to sign in again.' : 'The learner will not be able to sign in until reactivated.',
      cancelLabel: 'Cancel',
      confirmLabel: active == 1 ? 'Reactivate' : 'Deactivate',
      confirmColor: active == 1 ? NumoraUI.green : NumoraUI.red,
    );
    if (!confirmed) return;
    await TeacherApi.updateStudent(token, id, {'active': active == 1});
    await _refresh();
  }

  Future<void> _resetSyncKey() async {
    final appState = context.read<AppState>();
    final token = appState.teacherToken;
    final id = _studentId;
    if (token == null || id == null) return;
    final confirmed = await ConfirmModal.show(
      context,
      title: 'Reset device link?',
      message: 'The learner will need to enrol again on their device.',
      cancelLabel: 'Cancel',
      confirmLabel: 'Reset Link',
      confirmColor: NumoraUI.orange,
    );
    if (!confirmed) return;
    await TeacherApi.updateStudent(token, id, {'reset_sync_key': true});
    await _refresh();
  }

  Future<void> _deleteLearner() async {
    final appState = context.read<AppState>();
    final token = appState.teacherToken;
    final id = _studentId;
    if (token == null || id == null) return;
    final confirmed = await ConfirmModal.show(
      context,
      title: 'Delete learner?',
      message: 'This permanently deletes the learner and ALL of their sessions and progress.',
      cancelLabel: 'Keep Learner',
      confirmLabel: 'Delete Forever',
      confirmColor: NumoraUI.red,
    );
    if (!confirmed) return;
    final result = await TeacherApi.deleteStudent(token, id);
    if (!mounted) return;
    if (result['ok'] == true) {
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['error'] as String? ?? 'Could not delete.')));
    }
  }

  Future<void> _exportCsv() async {
    final appState = context.read<AppState>();
    final token = appState.teacherToken;
    final id = _studentId;
    if (token == null || id == null) {
      // Local-only: share the CSV rows we know about.
      final mine = (await allLocalRecords()).where((r) => '${r['username'] ?? ''}'.toLowerCase() == _username.toLowerCase()).toList();
      final rows = ['played_at,activity,activity_id,stars,score,total,correct,level,completed,sync_status'];
      for (final r in mine) {
        rows.add('${r['completed_at'] ?? r['played_at'] ?? ''},${r['activity_title'] ?? ''},${r['activity_id'] ?? ''},${r['stars'] ?? 0},${r['score'] ?? 0},${r['total'] ?? ''},${r['correct'] ?? ''},${r['level'] ?? ''},${r['completed'] == true},${r['sync_status'] ?? ''}');
      }
      await SharePlus.instance.share(ShareParams(text: rows.join('\n'), subject: 'numora-$_username-report.csv'));
      return;
    }
    final result = await TeacherApi.reportCsv(token, {'student_id': id});
    if (!mounted) return;
    if (result['ok'] == true && result['data'] is String) {
      await SharePlus.instance.share(ShareParams(text: result['data'] as String, subject: 'numora-$_username-report.csv'));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result['error'] as String? ?? 'Could not export CSV.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final detail = _detail;
    final student = Map<String, dynamic>.from(detail?['student'] as Map? ?? const {});
    final sessions = (detail?['sessions'] as List?) ?? const [];
    final progress = (detail?['progress'] as List?) ?? const [];
    final localOnly = _localOnly || detail?['local_only'] == true;
    final serverManaged = _studentId != null && !localOnly;
    final totalStars = (detail?['total_stars'] as num?) ?? sessions.fold<num>(0, (sum, s) => sum + (num.tryParse('${(s as Map)['stars'] ?? 0}') ?? 0));
    final avgAccuracy = detail?['avg_accuracy'];
    final duration = _duration(detail?['duration_seconds']);
    final completed = detail?['completed_sessions'] ?? sessions.where((s) => (s as Map)['completed'] != false).length;
    final unfinished = detail?['unfinished_sessions'] ?? sessions.where((s) => (s as Map)['completed'] == false).length;
    final correct = detail?['questions_correct'] ?? 0;
    final attempted = detail?['questions_attempted'] ?? 0;
    final progressPercent = detail?['overall_progress_percent'] ?? 0;
    final currentTitle = detail?['current_session_title'] ?? 'All sessions complete';
    final currentNumber = detail?['current_session_number'];
    final latestLives = detail?['latest_lives'];
    final lastPlayed = '${detail?['last_played'] ?? ''}';
    final lastPlayedDay = lastPlayed.length >= 10 ? lastPlayed.substring(0, 10) : '—';
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 760 ? 4 : 2;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Learner')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (detail == null && sessions.isEmpty) {
      return GameScreen(
        icon: '🔍',
        title: 'Learner not found',
        onBack: () => Navigator.pop(context),
        child: const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('No records for this learner on the server or this device.'))),
      );
    }

    return GameScreen(
      icon: '👩‍🎓',
      title: '${student['display_name'] ?? _username}',
      subtitle: '@$_username',
      onBack: () => Navigator.pop(context),
      headerRight: IconButton(icon: const Icon(Icons.edit_rounded), onPressed: () => setState(() => _editing = !_editing)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_serverUnavailable)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFFF3E0), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFFFCC80))),
              child: const Text('Showing records saved on this device.', style: TextStyle(color: Color(0xFF8A4B00), fontWeight: FontWeight.w700, fontSize: NumoraType.tiny)),
            ),
          const SizedBox(height: 4),
          // Header card
          NumoraCard(
            child: Row(
              children: [
                NumoraAvatar(avatarId: '${student['avatar'] ?? '🦊'}', size: 84),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${student['display_name'] ?? _username}', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.heading)),
                      Text('@$_username${student['class_name'] != null && '${student['class_name']}'.trim().isNotEmpty ? ' · ${student['class_name']}' : ''}', style: const TextStyle(color: NumoraUI.mutedText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(student['active'] == 0 ? 'Inactive' : 'Active', style: TextStyle(color: student['active'] == 0 ? NumoraUI.redDark : NumoraUI.greenDark, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Edit details
          if (_editing) ...[
            const SizedBox(height: 10),
            NumoraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Edit learner', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  TextField(controller: _displayName, textCapitalization: TextCapitalization.words, decoration: const InputDecoration(labelText: 'Display name')),
                  TextField(controller: _className, decoration: const InputDecoration(labelText: 'Class')),
                  const SizedBox(height: 10),
                  GameButton(label: 'Save changes', onPressed: _saveDetails, color: NumoraUI.green, darkColor: NumoraUI.greenDark, fontSize: 16, minHeight: 46),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          // Headline progress
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Session progress', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                    ),
                    Text('$progressPercent%', style: const TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: ((num.tryParse('$progressPercent') ?? 0) / 100).clamp(0, 1).toDouble(),
                    minHeight: 10,
                    backgroundColor: NumoraUI.softFill,
                    color: NumoraUI.green,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  currentNumber == null ? 'Every session is complete.' : 'Current: Session $currentNumber · $currentTitle',
                  style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Completed $completed · Unfinished $unfinished · Last played $lastPlayedDay${latestLives == null ? '' : ' · ❤️ $latestLives lives left'}',
                  style: const TextStyle(color: NumoraUI.mutedText, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Stats grid
          GridView.count(
            crossAxisCount: columns,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: width >= 760 ? 2.8 : 2.2,
            children: [
              _stat('Sessions', '${sessions.length}'),
              _stat('Completed', '$completed'),
              _stat('Unfinished', '$unfinished'),
              _stat('Stars', '$totalStars'),
              _stat('Accuracy', avgAccuracy == null ? '—' : '$avgAccuracy%'),
              _stat('Correct answers', '$correct/$attempted'),
              _stat('Time played', duration),
              _stat('Saved on device', '${_detail?['local_pending'] ?? 0}'),
            ],
          ),
          const SizedBox(height: 12),
          // Device / enrollment panel
          if (!localOnly)
            NumoraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Device and account', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny)),
                  const SizedBox(height: 4),
                  Builder(builder: (context) {
                    final enrolled = student['enrolled_at'];
                    if (enrolled != null && '$enrolled'.trim().isNotEmpty) {
                      final date = '$enrolled';
                      final day = date.length >= 10 ? date.substring(0, 10) : date;
                      return Text('Linked on $day. The learner signs in on their own device.', style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny));
                    }
                    return const Text('Not linked yet — the learner has not signed in on a device.', style: TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny));
                  }),
                ],
              ),
            )
          else
            NumoraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Device and account', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny)),
                  const SizedBox(height: 4),
                  const Text('This learner has no server link yet — only records saved on this device are shown.', style: TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          // Eight-session progress
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Eight-session progress', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                const SizedBox(height: 8),
                for (final sessionInfo in kSessions)
                  _sessionRow(sessionInfo, sessions),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Progress over time
          if (progress.isNotEmpty)
            NumoraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Progress over time', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                  const SizedBox(height: 10),
                  SizedBox(height: 110, child: _AccuracyChart(days: progress.whereType<Map>().toList())),
                ],
              ),
            ),
          const SizedBox(height: 12),
          // Activity history
          const Text('Activity history', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
          const SizedBox(height: 6),
          if (sessions.isEmpty) const Text('No activity yet.', style: TextStyle(color: NumoraUI.mutedText)),
          for (final raw in sessions.take(30))
            _historyTile(Map<String, dynamic>.from(raw as Map)),
          const SizedBox(height: 12),
          // Manage actions
          if (serverManaged) ...[
            const Text('Device and account', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(onPressed: _resetSyncKey, child: const Text('Reset device link')),
                OutlinedButton(onPressed: _toggleActive, child: Text(student['active'] == 0 ? 'Reactivate learner' : 'Deactivate learner')),
                OutlinedButton(onPressed: _deleteLearner, style: OutlinedButton.styleFrom(foregroundColor: NumoraUI.redDark), child: const Text('Delete learner')),
              ],
            ),
            const SizedBox(height: 12),
          ],
          GameButton(label: 'Export CSV', icon: const Icon(Icons.download, color: Colors.white), onPressed: _exportCsv, color: NumoraUI.blue, darkColor: NumoraUI.blueDark),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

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

  Widget _stat(String label, String value) {
    return NumoraCard(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
          Text(label, style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w700, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _sessionRow(SessionInfo info, List<dynamic> sessions) {
    final mine = sessions.where((raw) {
      final m = raw as Map;
      final number = m['session_number'];
      if (number != null) return number == info.number;
      return '${m['activity_id']}' == info.activityId;
    }).toList();
    final completed = mine.any((raw) => (raw as Map)['completed'] != false);
    final started = mine.isNotEmpty;
    final label = completed ? 'Completed' : (started ? 'Started' : 'Pending');
    final color = completed ? NumoraUI.greenDark : (started ? NumoraUI.yellowDark : NumoraUI.mutedText);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(info.icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(child: Text('Session ${info.number} · ${info.title}', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny))),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _historyTile(Map<String, dynamic> session) {
    final total = session['total'];
    final correct = session['correct'];
    final completed = session['completed'] != false;
    final date = '${session['played_at'] ?? session['completed_at'] ?? ''}';
    final day = date.length >= 10 ? date.substring(0, 10) : '—';
    final pct = (total is num && total > 0 && correct is num) ? '${((correct * 1000) / total / 10).round()}%' : '—';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: NumoraUI.cardBorder)),
        child: Row(
          children: [
            Text(completed ? '✅' : '🕓', style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${session['activity_title'] ?? session['activity_id'] ?? 'Activity'}', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny)),
                  Text('$day · ⭐ ${session['stars'] ?? 0} · $pct · ${correct ?? '?'}/${total ?? '?'} correct${session['lives_remaining'] == null ? '' : ' · ❤️ ${session['lives_remaining']}'}${session['duration_seconds'] == null ? '' : ' · ${_duration(session['duration_seconds'])}'}', style: const TextStyle(color: NumoraUI.mutedText, fontSize: 11, fontWeight: FontWeight.w600)),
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

class _AccuracyChart extends StatelessWidget {
  const _AccuracyChart({required this.days});
  final List<Map> days;

  @override
  Widget build(BuildContext context) {
    final recent = days.reversed.take(14).toList().reversed.toList();
    if (recent.isEmpty) return const SizedBox.shrink();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final day in recent)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('${(num.tryParse('${day['accuracy'] ?? ''}') ?? 0).round()}', style: const TextStyle(fontSize: 9, color: NumoraUI.mutedText, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Container(
                    height: (num.tryParse('${day['accuracy'] ?? '0'}') ?? 0).clamp(0, 100).toDouble() * 0.72 + 4,
                    decoration: BoxDecoration(color: NumoraUI.blue, borderRadius: BorderRadius.circular(4)),
                  ),
                  const SizedBox(height: 2),
                  Text('${day['day'] ?? ''}'.length >= 10 ? '${day['day']}'.substring(8, 10) : '—', style: const TextStyle(fontSize: 9, color: NumoraUI.faintText, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
