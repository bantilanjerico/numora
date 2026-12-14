/// Avatar catalogue, carried over 1:1 from the React Native app's
/// constants/avatars.js. Animals are emoji glyphs; humans and robots are
/// procedural descriptor sets rendered by the AvatarPainter widget.
class AvatarInfo {
  const AvatarInfo({
    required this.id,
    required this.name,
    required this.kind,
    required this.bg,
    this.emoji,
    this.skin,
    this.hair,
    this.hairStyle,
    this.top,
    this.topStyle,
    this.expression,
    this.accessory,
    this.head,
    this.body,
    this.face,
    this.shell,
    this.accent,
    this.eye,
    this.mouth,
    this.antenna,
  });

  final String id;
  final String name;
  final String kind; // 'animal' | 'human' | 'robot'
  final String bg;
  final String? emoji;
  // Human fields
  final String? skin;
  final String? hair;
  final String? hairStyle;
  final String? top;
  final String? topStyle;
  final String? expression;
  final String? accessory;
  // Robot fields
  final String? head;
  final String? body;
  final String? face;
  final String? shell;
  final String? accent;
  final String? eye;
  final String? mouth;
  final String? antenna;
}

const List<AvatarInfo> kAnimalAvatars = [
  AvatarInfo(id: '🦊', name: 'Fox', kind: 'animal', emoji: '🦊', bg: '#EAF4FF'),
  AvatarInfo(id: '🐼', name: 'Panda', kind: 'animal', emoji: '🐼', bg: '#F2F2F2'),
  AvatarInfo(id: '🐸', name: 'Frog', kind: 'animal', emoji: '🐸', bg: '#EAFBF0'),
  AvatarInfo(id: '🦁', name: 'Lion', kind: 'animal', emoji: '🦁', bg: '#FFF6E0'),
  AvatarInfo(id: '🐙', name: 'Octopus', kind: 'animal', emoji: '🐙', bg: '#F5EBFF'),
  AvatarInfo(id: '🦄', name: 'Unicorn', kind: 'animal', emoji: '🦄', bg: '#FFF0F7'),
  AvatarInfo(id: '🐢', name: 'Turtle', kind: 'animal', emoji: '🐢', bg: '#E9FFF7'),
  AvatarInfo(id: '🐝', name: 'Bee', kind: 'animal', emoji: '🐝', bg: '#FFFBE6'),
];

const List<AvatarInfo> kHumanAvatars = [
  AvatarInfo(id: 'human-01', name: 'Milo', kind: 'human', bg: '#EAF4FF', skin: '#F2C9A0', hair: '#2B2118', hairStyle: 'short', top: '#3B82F6', topStyle: 'tee', expression: 'smile', accessory: 'none'),
  AvatarInfo(id: 'human-02', name: 'Kai', kind: 'human', bg: '#FFF3E6', skin: '#C68642', hair: '#111827', hairStyle: 'spiky', top: '#F97316', topStyle: 'hoodie', expression: 'grin', accessory: 'freckles'),
  AvatarInfo(id: 'human-03', name: 'Arjun', kind: 'human', bg: '#EAFBF0', skin: '#A97142', hair: '#171717', hairStyle: 'sidePart', top: '#22C55E', topStyle: 'collar', expression: 'smile', accessory: 'glasses'),
  AvatarInfo(id: 'human-04', name: 'Ben', kind: 'human', bg: '#FFF0F0', skin: '#FFD8B5', hair: '#E8C15A', hairStyle: 'curly', top: '#EF4444', topStyle: 'tee', expression: 'wink', accessory: 'none'),
  AvatarInfo(id: 'human-05', name: 'Noah', kind: 'human', bg: '#F1EBFF', skin: '#6B4226', hair: '#1F1B18', hairStyle: 'short', top: '#8B5CF6', topStyle: 'hoodie', expression: 'smile', accessory: 'headphones'),
  AvatarInfo(id: 'human-06', name: 'Leo', kind: 'human', bg: '#FFFBE6', skin: '#D9A066', hair: '#B45309', hairStyle: 'short', top: '#FACC15', topStyle: 'tee', expression: 'grin', accessory: 'cap'),
  AvatarInfo(id: 'human-07', name: 'Sam', kind: 'human', bg: '#E6FFFA', skin: '#C68642', hair: '#5B3A29', hairStyle: 'curly', top: '#14B8A6', topStyle: 'collar', expression: 'smile', accessory: 'starClip'),
  AvatarInfo(id: 'human-08', name: 'Eli', kind: 'human', bg: '#E0F2FE', skin: '#4A2C1D', hair: '#0F0F0F', hairStyle: 'fade', top: '#0EA5E9', topStyle: 'hoodie', expression: 'surprised', accessory: 'glasses'),
  AvatarInfo(id: 'human-09', name: 'Ava', kind: 'human', bg: '#FFF0F7', skin: '#FFD8B5', hair: '#6B3E26', hairStyle: 'pigtails', top: '#EC4899', topStyle: 'dress', expression: 'smile', accessory: 'bow'),
  AvatarInfo(id: 'human-10', name: 'Mia', kind: 'human', bg: '#FFF8E7', skin: '#D9A066', hair: '#1C1917', hairStyle: 'bob', top: '#F59E0B', topStyle: 'tee', expression: 'grin', accessory: 'flower'),
  AvatarInfo(id: 'human-11', name: 'Zara', kind: 'human', bg: '#F5EBFF', skin: '#8D5524', hair: '#201714', hairStyle: 'curly', top: '#A855F7', topStyle: 'dress', expression: 'smile', accessory: 'glasses'),
  AvatarInfo(id: 'human-12', name: 'Lily', kind: 'human', bg: '#E9FFF7', skin: '#F7D7C4', hair: '#B91C1C', hairStyle: 'long', top: '#10B981', topStyle: 'dress', expression: 'smile', accessory: 'headband'),
  AvatarInfo(id: 'human-13', name: 'Nia', kind: 'human', bg: '#FFF0F3', skin: '#5C3A21', hair: '#111111', hairStyle: 'afroPuffs', top: '#FB7185', topStyle: 'tee', expression: 'grin', accessory: 'starClip'),
  AvatarInfo(id: 'human-14', name: 'Sofia', kind: 'human', bg: '#E6FAFF', skin: '#C68642', hair: '#4B2E1E', hairStyle: 'bun', top: '#06B6D4', topStyle: 'dress', expression: 'wink', accessory: 'headphones'),
  AvatarInfo(id: 'human-15', name: 'Ruby', kind: 'human', bg: '#EAF1FF', skin: '#E0AC69', hair: '#D4A017', hairStyle: 'ponytail', top: '#2563EB', topStyle: 'collar', expression: 'smile', accessory: 'none'),
  AvatarInfo(id: 'human-16', name: 'Amara', kind: 'human', bg: '#FFE9EE', skin: '#3D2314', hair: '#0B0B0B', hairStyle: 'braids', top: '#E11D48', topStyle: 'dress', expression: 'smile', accessory: 'glasses'),
];

const List<AvatarInfo> kRobotAvatars = [
  AvatarInfo(id: 'robot-01', name: 'Bolt', kind: 'robot', bg: '#E8F4FF', head: 'round', body: 'round', face: '#153A5B', shell: '#4DA3FF', accent: '#FFD166', eye: 'round', mouth: 'smile', antenna: 'ball'),
  AvatarInfo(id: 'robot-02', name: 'Pip', kind: 'robot', bg: '#FFF7E0', head: 'square', body: 'square', face: '#4A2C00', shell: '#F7B731', accent: '#FF6B35', eye: 'pixel', mouth: 'grid', antenna: 'double'),
  AvatarInfo(id: 'robot-03', name: 'Nova', kind: 'robot', bg: '#F3EDFF', head: 'dome', body: 'capsule', face: '#2A1450', shell: '#A78BFA', accent: '#5EEAD4', eye: 'visor', mouth: 'line', antenna: 'star'),
  AvatarInfo(id: 'robot-04', name: 'Zed', kind: 'robot', bg: '#E8FFF5', head: 'wide', body: 'square', face: '#0F2E21', shell: '#34D399', accent: '#FDE047', eye: 'three', mouth: 'speaker', antenna: 'bolt'),
  AvatarInfo(id: 'robot-05', name: 'Luma', kind: 'robot', bg: '#FFF0F7', head: 'capsule', body: 'round', face: '#4A1230', shell: '#F472B6', accent: '#FFFFFF', eye: 'heart', mouth: 'smile', antenna: 'spring'),
  AvatarInfo(id: 'robot-06', name: 'Rex', kind: 'robot', bg: '#FFF3E8', head: 'rectangle', body: 'trapezoid', face: '#3B1A05', shell: '#FB923C', accent: '#38BDF8', eye: 'cross', mouth: 'grid', antenna: 'none'),
  AvatarInfo(id: 'robot-07', name: 'Cosmo', kind: 'robot', bg: '#E6FFFC', head: 'square', body: 'round', face: '#0C2F3A', shell: '#2DD4BF', accent: '#C4B5FD', eye: 'single', mouth: 'line', antenna: 'dish'),
  AvatarInfo(id: 'robot-08', name: 'Bit', kind: 'robot', bg: '#FFECEE', head: 'round', body: 'capsule', face: '#3B0A12', shell: '#F87171', accent: '#FDE68A', eye: 'mixed', mouth: 'speaker', antenna: 'none'),
];

class AvatarCategory {
  const AvatarCategory({required this.id, required this.label, required this.icon, required this.avatars});
  final String id;
  final String label;
  final String icon;
  final List<AvatarInfo> avatars;
}

const List<AvatarCategory> kAvatarCategories = [
  AvatarCategory(id: 'animals', label: 'Animals', icon: '🐾', avatars: kAnimalAvatars),
  AvatarCategory(id: 'humans', label: 'Humans', icon: '🧑', avatars: kHumanAvatars),
  AvatarCategory(id: 'robots', label: 'Robots', icon: '🤖', avatars: kRobotAvatars),
];

const List<AvatarInfo> kAllAvatars = [...kAnimalAvatars, ...kHumanAvatars, ...kRobotAvatars];

/// Animal ids in registration order (the trail shown on the sign-up form).
const List<String> kAnimalIds = ['🦊', '🐼', '🐸', '🦁', '🐙', '🦄', '🐢', '🐝'];

const String kDefaultAvatar = '🦊';

AvatarInfo? getAvatar(String? id) {
  if (id == null) return null;
  for (final avatar in kAllAvatars) {
    if (avatar.id == id) return avatar;
  }
  return null;
}

AvatarCategory? getAvatarCategory(String? id) {
  final avatar = getAvatar(id);
  if (avatar == null) return null;
  for (final category in kAvatarCategories) {
    if (category.avatars.contains(avatar)) return category;
  }
  return null;
}

bool isKnownAvatar(String? id) => getAvatar(id) != null;
