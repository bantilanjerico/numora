import 'dart:math';

import '../core/storage.dart';
import 'question_pool.dart';

String _normaliseUser(String username) => username.trim().toLowerCase();

/// Persisted state for one unfinished session attempt.
///
/// The full 50-item deck is saved together with the used IDs and current
/// index. Reopening the app resumes the same deck, so a question can never
/// appear twice inside one attempt.
class SessionAttempt {
  SessionAttempt({
    required this.username,
    required this.activityId,
    required this.levelId,
    required this.attemptId,
    required this.items,
    required this.index,
    required this.lives,
    required this.score,
    required this.correct,
    required this.wrong,
    required this.startedAt,
    required this.usedIds,
    Map<String, dynamic>? extra,
  }) : extra = extra ?? <String, dynamic>{};

  final String username;
  final String activityId;
  final String levelId;
  final String attemptId;
  final List<SessionItem> items;
  int index;
  int lives;
  int score;
  int correct;
  int wrong;
  DateTime startedAt;
  final Set<String> usedIds;
  Map<String, dynamic> extra;

  bool get isComplete => index >= items.length;
  int get total => items.length;
  SessionItem get current => items[index.clamp(0, items.length - 1)];

  static String storageKey(String username, String activityId, String levelId) =>
      'numora_attempt_${_normaliseUser(username)}_${activityId}_${levelId.trim().toLowerCase()}';

  /// Creates a brand-new attempt, replacing any unfinished one. Only call this
  /// for an explicit new start / retry / play-again.
  static Future<SessionAttempt> start({
    required String username,
    required String activityId,
    String levelId = 'default',
    int count = kSessionQuestionCount,
    Random? random,
    int lives = 5,
  }) async {
    final key = storageKey(username, activityId, levelId);
    if (_normaliseUser(username).isNotEmpty) {
      await Store.instance.remove(key);
    }
    final items = SessionQuestionPool.generate(activityId, levelId: levelId, count: count, random: random);
    for (final item in items) {
      SessionQuestionPool.validate(activityId, item);
    }
    if (SessionQuestionPool.hasDuplicates(activityId, items)) {
      throw StateError('$activityId generated duplicate questions');
    }
    final attempt = SessionAttempt(
      username: username,
      activityId: activityId,
      levelId: levelId,
      attemptId: '${DateTime.now().microsecondsSinceEpoch}-${random?.nextInt(1 << 30) ?? Random().nextInt(1 << 30)}',
      items: List.unmodifiable(items),
      index: 0,
      lives: lives,
      score: 0,
      correct: 0,
      wrong: 0,
      startedAt: DateTime.now(),
      usedIds: <String>{},
    );
    await attempt.save();
    return attempt;
  }

  /// Loads an unfinished attempt if it is still valid. Corrupt or complete
  /// attempts are discarded instead of being resumed.
  static Future<SessionAttempt?> resume({
    required String username,
    required String activityId,
    String levelId = 'default',
    int count = kSessionQuestionCount,
  }) async {
    if (_normaliseUser(username).isEmpty) return null;
    final raw = await Store.instance.readJsonMap(storageKey(username, activityId, levelId));
    if (raw == null) return null;
    final activity = '${raw['activityId'] ?? ''}';
    final storedItems = raw['items'];
    if (activity != activityId || storedItems is! List) {
      await Store.instance.remove(storageKey(username, activityId, levelId));
      return null;
    }
    final items = <SessionItem>[];
    for (final value in storedItems) {
      final item = SessionItem.fromJson(value);
      if (item == null) {
        await Store.instance.remove(storageKey(username, activityId, levelId));
        return null;
      }
      try {
        SessionQuestionPool.validate(activityId, item);
      } catch (_) {
        await Store.instance.remove(storageKey(username, activityId, levelId));
        return null;
      }
      items.add(item);
    }
    if (items.length != count || SessionQuestionPool.hasDuplicates(activityId, items)) {
      await Store.instance.remove(storageKey(username, activityId, levelId));
      return null;
    }
    final index = _asInt(raw['index']).clamp(0, items.length);
    if (index >= items.length) {
      await Store.instance.remove(storageKey(username, activityId, levelId));
      return null;
    }
    final used = <String>{};
    final rawUsed = raw['usedIds'];
    if (rawUsed is List) {
      for (final value in rawUsed) {
        if ('$value'.isNotEmpty) used.add('$value');
      }
    }
    // The deck is pre-generated and ordered, so every item before the current
    // index has definitely been shown. Never trust a shortened used list.
    for (var i = 0; i < index; i++) {
      used.add(items[i].id);
    }
    final currentId = items[index].id;
    if (used.contains(currentId)) {
      // The saved position points at an already-used item. Move to the next
      // genuinely unused question rather than showing a duplicate.
      var next = index + 1;
      while (next < items.length && used.contains(items[next].id)) {
        next++;
      }
      if (next >= items.length) {
        await Store.instance.remove(storageKey(username, activityId, levelId));
        return null;
      }
      return SessionAttempt._fromRaw(
        raw,
        items,
        next,
        used,
      )..save();
    }
    return SessionAttempt._fromRaw(raw, items, index, used);
  }

  static SessionAttempt _fromRaw(
    Map<String, dynamic> raw,
    List<SessionItem> items,
    int index,
    Set<String> used,
  ) {
    final extraRaw = raw['extra'];
    return SessionAttempt(
      username: '${raw['username'] ?? ''}',
      activityId: '${raw['activityId'] ?? ''}',
      levelId: '${raw['levelId'] ?? 'default'}',
      attemptId: '${raw['attemptId'] ?? ''}',
      items: items,
      index: index,
      lives: _asInt(raw['lives']).clamp(0, 5),
      score: _asInt(raw['score']),
      correct: _asInt(raw['correct']),
      wrong: _asInt(raw['wrong']),
      startedAt: DateTime.tryParse('${raw['startedAt'] ?? ''}') ?? DateTime.now(),
      usedIds: used,
      extra: extraRaw is Map ? extraRaw.map((k, v) => MapEntry('$k', v)) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'version': 1,
        'username': username,
        'activityId': activityId,
        'levelId': levelId,
        'attemptId': attemptId,
        'index': index,
        'lives': lives,
        'score': score,
        'correct': correct,
        'wrong': wrong,
        'startedAt': startedAt.toIso8601String(),
        'usedIds': usedIds.toList(),
        'items': [for (final item in items) item.toJson()],
        'extra': extra,
      };

  Future<void> save() async {
    if (_normaliseUser(username).isEmpty) return;
    await Store.instance.writeJson(storageKey(username, activityId, levelId), toJson());
  }

  /// Marks the current item as shown. Throws if the deck ever tries to serve
  /// the same ID twice.
  void markShown() {
    final id = current.id;
    if (!usedIds.add(id)) {
      throw StateError('Duplicate question $id in $activityId');
    }
  }

  /// Moves to the next pre-generated item. Does not reset [usedIds].
  bool advance() {
    if (index >= items.length) return false;
    usedIds.add(items[index].id);
    index++;
    return index < items.length;
  }

  Future<void> discard() async {
    if (_normaliseUser(username).isEmpty) return;
    await Store.instance.remove(storageKey(username, activityId, levelId));
  }

  static int _asInt(dynamic value) {
    if (value is num && value.isFinite) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }
}
