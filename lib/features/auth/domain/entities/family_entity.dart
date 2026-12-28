class FamilyEntity {
  final String id;
  final String name;
  final String code;
  final String createdBy;
  final DateTime createdAt;
  final String dayMode; // 'school' or 'vacation'
  final String? familyPassword;
  final Map<String, String> childDayModes;

  const FamilyEntity({
    required this.id,
    required this.name,
    required this.code,
    required this.createdBy,
    required this.createdAt,
    this.dayMode = 'school',
    this.familyPassword = 'password123',
    this.childDayModes = const {},
  });
}
