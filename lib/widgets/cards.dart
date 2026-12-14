import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/numora_theme.dart';
import '../core/avatars.dart';
import 'avatar.dart';

Color _hex(String hex) {
  var value = hex.replaceFirst('#', '');
  if (value.length == 6) value = 'FF$value';
  return Color(int.parse(value, radix: 16));
}

/// 3D "floating island" session card with a glossy icon coin.
class SessionMenuCard extends StatefulWidget {
  const SessionMenuCard({
    super.key,
    required this.number,
    required this.title,
    required this.icon,
    required this.blurb,
    required this.locked,
    required this.completed,
    required this.onTap,
    this.lockMessage,
  });

  final int number;
  final String title;
  final String icon;
  final String blurb;
  final bool locked;
  final bool completed;
  final VoidCallback? onTap;
  final String? lockMessage;

  @override
  State<SessionMenuCard> createState() => _SessionMenuCardState();
}

class _SessionMenuCardState extends State<SessionMenuCard> with SingleTickerProviderStateMixin {
  late final AnimationController _glimmer;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _glimmer = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _glimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final unlocked = !widget.locked;
    final accent = switch (widget.number % 4) {
      1 => const Color(0xFFFFA94D),
      2 => const Color(0xFF4CAF50),
      3 => const Color(0xFF5AA9E6),
      _ => const Color(0xFFB77BD6),
    };
    final faceTop = unlocked ? const Color(0xFFFFFFFF) : const Color(0xFFF0F3F6);
    final faceBottom = unlocked ? const Color(0xFFEAF2FA) : const Color(0xFFE3E8EC);
    final accentSoft = Color.lerp(accent, Colors.white, 0.35)!;

    return Semantics(
      button: true,
      enabled: unlocked,
      label: widget.locked ? '${widget.title}, locked. ${widget.lockMessage ?? ''}' : 'Start session ${widget.number}: ${widget.title}',
      child: GestureDetector(
        onTapDown: unlocked ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: unlocked ? () => setState(() => _pressed = false) : null,
        onTapUp: unlocked ? (_) => setState(() => _pressed = false) : null,
        onTap: unlocked ? widget.onTap : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 90),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Big soft drop shadow — the card floats above the path.
              Positioned(
                left: 6,
                right: 6,
                top: 10,
                bottom: -6,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(color: accent.withValues(alpha: unlocked ? 0.35 : 0.08), blurRadius: 18, offset: const Offset(0, 10)),
                      const BoxShadow(color: Color(0x220F3C63), blurRadius: 4, offset: Offset(0, 3)),
                    ],
                  ),
                ),
              ),
              // The floating card body.
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [faceTop, faceBottom],
                  ),
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
                child: Row(
                  children: [
                    // Glossy icon coin — raised island with inner shadow.
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              center: const Alignment(-0.3, -0.35),
                              colors: [Colors.white, accentSoft, accent],
                              stops: const [0.0, 0.55, 1.0],
                            ),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.8), width: 3),
                            boxShadow: [
                              BoxShadow(color: accent.withValues(alpha: 0.5), blurRadius: 10, offset: const Offset(0, 5)),
                              const BoxShadow(color: Color(0x330F3C63), blurRadius: 2, offset: Offset(0, 2)),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            widget.icon,
                            style: TextStyle(
                              fontSize: 36,
                              color: unlocked ? null : const Color(0xFF9AA7B4),
                              shadows: const [Shadow(color: Colors.white54, offset: Offset(0, 1), blurRadius: 1)],
                            ),
                          ),
                        ),
                        if (widget.completed)
                          const Positioned(
                            right: -5,
                            bottom: -5,
                            child: CircleAvatar(
                              radius: 15,
                              backgroundColor: Color(0xFF4CAF50),
                              child: Icon(Icons.check, size: 18, color: Colors.white),
                            ),
                          ),
                        if (widget.locked)
                          const Positioned(
                            right: -5,
                            bottom: -5,
                            child: CircleAvatar(
                              radius: 15,
                              backgroundColor: Color(0xFF5C7A8C),
                              child: Icon(Icons.lock_rounded, size: 15, color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              // Glossy number tab.
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [accentSoft, accent],
                                  ),
                                  boxShadow: const [BoxShadow(color: Color(0x33123456), blurRadius: 3, offset: Offset(0, 2))],
                                ),
                                child: Text(
                                  'SESSION ${widget.number}',
                                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2, shadows: [Shadow(color: Color(0x55000000), offset: Offset(0, 1))]),
                                ),
                              ),
                              if (widget.completed) ...[const SizedBox(width: 8), const Text('✓ Done', style: TextStyle(color: NumoraUI.greenDark, fontSize: 11, fontWeight: FontWeight.w800))],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(widget.title, style: const TextStyle(color: NumoraUI.text, fontSize: NumoraType.body, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(widget.blurb, style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, height: 1.3), maxLines: 2, overflow: TextOverflow.ellipsis),
                          if (widget.locked && widget.lockMessage != null) ...[
                            const SizedBox(height: 4),
                            Text('🔒 ${widget.lockMessage}', style: const TextStyle(color: NumoraUI.mutedText, fontSize: 11, fontWeight: FontWeight.w700)),
                          ],
                        ],
                      ),
                    ),
                    Icon(
                      widget.locked ? Icons.lock_rounded : Icons.chevron_right_rounded,
                      color: widget.locked ? const Color(0xFF9AA7B4) : NumoraUI.blueDark,
                      size: 30,
                    ),
                  ],
                ),
              ),
              // Glimmer sweep for unlocked cards.
              if (unlocked)
                AnimatedBuilder(
                  animation: _glimmer,
                  builder: (context, _) {
                    final t = _glimmer.value;
                    return Positioned(
                      left: -200 + 460 * t,
                      top: 0,
                      bottom: 0,
                      width: 90,
                      child: IgnorePointer(
                        child: Transform.rotate(
                          angle: -0.35,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Colors.white.withValues(alpha: 0.0), Colors.white.withValues(alpha: 0.35), Colors.white.withValues(alpha: 0.0)],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Glossy 3D-looking achievement coin.
class AchievementCard extends StatelessWidget {
  const AchievementCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.earned,
    this.tint = '#FFD93D',
    this.compact,
  });

  final String icon;
  final String title;
  final String description;
  final bool earned;
  final String tint;

  /// Smaller variant for grids on narrow phones: keeps the badge icon, name
  /// and earned state visible without overflowing a fixed-height tile. When
  /// null it follows the screen width automatically.
  final bool? compact;

  @override
  Widget build(BuildContext context) {
    final base = _hex(tint);
    final gold = const Color(0xFFFFD700);
    final rim = earned ? Color.lerp(base, gold, 0.7)! : const Color(0xFFC8D2DB);
    final face1 = earned ? Color.lerp(base, Colors.white, 0.65)! : const Color(0xFFE7ECF0);
    final face2 = earned ? Color.lerp(base, const Color(0xFF030B16), 0.15)! : const Color(0xFFD6DEE5);

    final compactNow = compact ?? MediaQuery.sizeOf(context).width < 400;
    final coinSize = compactNow ? 52.0 : 84.0;
    final innerSize = compactNow ? 40.0 : 68.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Outer rim.
        Container(
          width: coinSize,
          height: coinSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              center: const Alignment(-0.3, -0.4),
              colors: [Colors.white, rim, Color.lerp(rim, const Color(0xFF030B16), 0.45)!],
              stops: const [0.0, 0.6, 1.0],
            ),
            boxShadow: [
              BoxShadow(color: (earned ? gold : rim).withValues(alpha: 0.55), blurRadius: 12, offset: const Offset(0, 4)),
            ],
          ),
          alignment: Alignment.center,
          child: Container(
            width: innerSize,
            height: innerSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.3, -0.4),
                colors: [face1, face2],
              ),
            ),
            alignment: Alignment.center,
            child: Text(icon, style: TextStyle(fontSize: compactNow ? 22 : 34, color: earned ? null : const Color(0xFFB8C4CE))),
          ),
        ),
        SizedBox(height: compactNow ? 4 : 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(color: earned ? NumoraUI.text : NumoraUI.mutedText, fontSize: compactNow ? 10 : NumoraType.tiny, fontWeight: FontWeight.w800, height: 1.2),
          maxLines: compactNow ? 1 : 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (!compactNow) ...[
          const SizedBox(height: 3),
          Text(description, textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.softText, fontSize: 10, height: 1.2), maxLines: 3, overflow: TextOverflow.ellipsis),
        ],
        const SizedBox(height: 4),
        Text(earned ? '✨ Earned' : '🔒 Locked', style: TextStyle(color: earned ? NumoraUI.greenDark : NumoraUI.faintText, fontSize: 10, fontWeight: FontWeight.w800)),
      ],
    );
  }
}

/// Avatar picker grid with category tabs (Animals / Humans / Robots).
class AvatarPicker extends StatefulWidget {
  const AvatarPicker({super.key, required this.selectedId, required this.onSelected});

  final String selectedId;
  final ValueChanged<String> onSelected;

  @override
  State<AvatarPicker> createState() => _AvatarPickerState();
}

class _AvatarPickerState extends State<AvatarPicker> {
  int _categoryIndex = 0;

  @override
  Widget build(BuildContext context) {
    final categories = kAvatarCategories;
    final active = categories[_categoryIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < categories.length; i++) ...[
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: i == categories.length - 1 ? 0 : 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _categoryIndex = i),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                      decoration: BoxDecoration(
                        color: i == _categoryIndex ? NumoraUI.blueDark : Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: i == _categoryIndex ? NumoraUI.blueDark : NumoraUI.cardBorder, width: 2),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(categories[i].icon, style: const TextStyle(fontSize: 15)),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              categories[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: i == _categoryIndex ? Colors.white : NumoraUI.softText, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final avatar in active.avatars)
              GestureDetector(
                onTap: () => widget.onSelected(avatar.id),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    NumoraAvatar(avatarId: avatar.id, size: 64),
                    if (avatar.id == widget.selectedId)
                      const Positioned(
                        right: -4,
                        bottom: -4,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: Color(0xFF4CAF50),
                          child: Icon(Icons.check, size: 15, color: Colors.white),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
