class UserProfile {
  const UserProfile({
    this.name = 'Your Name',
    this.planName = 'Chief Pro',
    this.isPro = true,
  });

  final String name;
  final String planName;
  final bool isPro;

  String get initials => computeInitials(name);

  String get firstName {
    final w = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    return w.isEmpty ? name : w.first;
  }

  static String computeInitials(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return 'U';
    if (words.length == 1) {
      final w = words[0].toUpperCase();
      return w.length >= 2 ? w.substring(0, 2) : w;
    }
    return '${words.first[0]}${words.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({String? name, String? planName, bool? isPro}) {
    return UserProfile(
      name: name ?? this.name,
      planName: planName ?? this.planName,
      isPro: isPro ?? this.isPro,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'planName': planName,
        'isPro': isPro,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: json['name'] as String? ?? 'Your Name',
        planName: json['planName'] as String? ?? 'Chief Pro',
        isPro: json['isPro'] as bool? ?? true,
      );
}
