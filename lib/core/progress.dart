import 'accounts.dart';
import 'catalog.dart';
import 'progression.dart';
import 'sync.dart';

/// Streak rules.
/// gap == 0 (same day)  -> unchanged
/// gap == 1 (yesterday) -> +1
/// gap >= 2             -> reset to 1
int nextStreak(int? current, String? lastPlayedOn, String today) {
  if (lastPlayedOn == null || lastPlayedOn.isEmpty) return (current ?? 1).clamp(1, 1 << 30);
  final gap = _daysBetween(lastPlayedOn, today);
  final currentValue = current ?? 1;
  if (gap <= 0) return currentValue;
  if (gap == 1) return currentValue + 1;
  return 1;
}

int _daysBetween(String from, String to) {
  final a = DateTime.tryParse(from);
  final b = DateTime.tryParse(to);
  if (a == null || b == null) return 9999;
  final aDate = DateTime(a.year, a.month, a.day);
  final bDate = DateTime(b.year, b.month, b.day);
  return bDate.difference(aDate).inDays;
}

String _todayLocal() {
  final now = DateTime.now();
  String pad2(int n) => n.toString().padLeft(2, '0');
  return '${now.year}-${pad2(now.month)}-${pad2(now.day)}';
}

class FinishResult {
  const FinishResult({
    required this.stars,
    required this.xp,
    required this.newBest,
    required this.firstTime,
    required this.streak,
    required this.totalPoints,
    required this.badge,
    this.unknownActivity = false,
  });

  final int stars;
  final int xp;
  final bool newBest;
  final bool firstTime;
  final int streak;
  final int totalPoints;
  final String? badge;
  final bool unknownActivity;
}

/// The single funnel every finished activity goes through.
/// Mirrors services/progress.js finishActivity exactly.
Future<FinishResult> finishActivity({
  required String username,
  required String activityId,
  num stars = 0,
  num score = 0,
  String? level,
  num? total,
  num? correct,
  int? livesRemaining,
  DateTime? startedAt,
  DateTime? completedAt,
  bool completed = true,
}) async {
  final activity = getActivity(activityId);
  final earnedStars = stars.round().clamp(0, 1 << 30);
  if (activity == null) {
    return const FinishResult(
      stars: 0,
      xp: 0,
      newBest: false,
      firstTime: false,
      streak: 0,
      totalPoints: 0,
      badge: null,
      unknownActivity: true,
    );
  }

  final earnedXp = earnedStars * xpPerStar;
  final today = _todayLocal();
  final bestKey = (level != null && level.isNotEmpty) ? '$activityId:$level' : activityId;

  final current = await Accounts.getAccountData(username);
  final wasCompleted = (current['activitiesCompleted'] as List).contains(activityId);
  final bestByActivity = Map<String, dynamic>.from(current['bestByActivity'] as Map? ?? {});
  final previousBest = (bestByActivity[bestKey] as num?)?.toDouble() ?? 0;
  final scoreValue = score.toDouble();
  final newBest = scoreValue > previousBest;

  final withLevels = withActivityLevelCompleted(current, activityId, level);
  final activities = List<dynamic>.from(withLevels['activitiesCompleted'] as List? ?? []);
  if (!wasCompleted) activities.add(activityId);
  bestByActivity[bestKey] = previousBest > scoreValue ? previousBest : scoreValue;

  final streak = nextStreak(
    (current['streak'] as num?)?.toInt(),
    current['lastPlayedOn'] as String?,
    today,
  );

  final updated = <String, dynamic>{
    ...withLevels,
    'activitiesCompleted': activities,
    'totalPoints': ((withLevels['totalPoints'] as num?)?.toInt() ?? 0) + earnedStars,
    'xp': ((withLevels['xp'] as num?)?.toInt() ?? 0) + earnedXp,
    'bestByActivity': bestByActivity,
    'streak': streak,
    'lastPlayedOn': today,
  };
  await Accounts.setAccountData(username, updated);

  // Queue for sync, then flush in the background. The run survives a
  // restart even if the network is down.
  final completedTime = completedAt ?? DateTime.now();
  final startedTime = startedAt ?? completedTime;
  SessionInfo? session;
  for (final candidate in kSessions) {
    if (candidate.activityId == activityId) session = candidate;
  }
  try {
    await queueAndSync(username, {
      'activity_id': activityId,
      'activity_title': activity.title,
      'session_number': session?.number,
      'session_title': session?.title,
      'stars': earnedStars,
      'score': score,
      'total': total,
      'correct': correct,
      'level': level,
      'lives_remaining': livesRemaining,
      'completed': completed,
      'started_at': startedTime.toIso8601String(),
      'completed_at': completedTime.toIso8601String(),
      'duration_seconds': completedTime.difference(startedTime).inSeconds,
    });
  } catch (_) {}

  return FinishResult(
    stars: earnedStars,
    xp: earnedXp,
    newBest: newBest,
    firstTime: !wasCompleted,
    streak: streak,
    totalPoints: updated['totalPoints'] as int,
    badge: !wasCompleted ? 'badge-$activityId' : null,
  );
}

dynamic bestFor(Map<String, dynamic> data, String activityId, [String? level]) {
  final best = data['bestByActivity'];
  if (best is! Map) return 0;
  final key = (level != null && level.isNotEmpty) ? '$activityId:$level' : activityId;
  return best[key] ?? 0;
}

Map<String, dynamic> allBestsFor(Map<String, dynamic> data, String activityId) {
  final best = data['bestByActivity'];
  if (best is! Map) return {};
  return {
    for (final entry in best.entries)
      if ('${entry.key}' == activityId || '${entry.key}'.startsWith('$activityId:'))
        '${entry.key}': entry.value,
  };
}
