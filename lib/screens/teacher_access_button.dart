import 'package:flutter/material.dart';
import '../theme/numora_theme.dart';

/// The way into the teacher/administrator side of NUMORA.
/// A real, labelled card (not an underlined link), used on the welcome,
/// login, settings and sessions screens.
class TeacherAccessButton extends StatelessWidget {
  const TeacherAccessButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Teacher or Administrator Login',
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        elevation: 3,
        shadowColor: const Color(0x2912406F),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: NumoraGame.touch),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: NumoraUI.cardBorderBlue, width: 3),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(color: NumoraUI.softFill, borderRadius: BorderRadius.circular(16)),
                  alignment: Alignment.center,
                  child: const Text('🧑‍🏫', style: TextStyle(fontSize: 24)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Teacher / Admin Login', style: TextStyle(fontSize: NumoraType.label, fontWeight: FontWeight.w800, color: NumoraWorld.ink)),
                      SizedBox(height: 2),
                      Text('For teachers and administrators', style: TextStyle(fontSize: NumoraType.tiny, fontWeight: FontWeight.w700, color: NumoraUI.mutedText)),
                    ],
                  ),
                ),
                const Text('›', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: NumoraUI.blueDark)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
