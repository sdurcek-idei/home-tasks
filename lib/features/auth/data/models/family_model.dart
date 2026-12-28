import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/family_entity.dart';

class FamilyModel extends FamilyEntity {
  const FamilyModel({
    required super.id,
    required super.name,
    required super.code,
    required super.createdBy,
    required super.createdAt,
    super.dayMode,
    super.familyPassword,
    super.childDayModes,
  });

  factory FamilyModel.fromMap(Map<String, Object?> map, String documentId) {
    DateTime parseDateTime(Object? val) {
      if (val is Timestamp) return val.toDate();
      if (val is String) return DateTime.parse(val);
      return DateTime.now();
    }

    final rawChildModes = map['childDayModes'];
    Map<String, String> parsedChildModes = {};
    if (rawChildModes is Map) {
      rawChildModes.forEach((key, value) {
        if (key is String && value is String) {
          parsedChildModes[key] = value;
        }
      });
    }

    return FamilyModel(
      id: documentId,
      name: (map['name'] ?? '') as String,
      code: (map['code'] ?? '') as String,
      createdBy: (map['createdBy'] ?? '') as String,
      createdAt: parseDateTime(map['createdAt']),
      dayMode: (map['dayMode'] ?? 'school') as String,
      familyPassword: (map['familyPassword'] ?? 'password123') as String?,
      childDayModes: parsedChildModes,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'name': name,
      'code': code,
      'createdBy': createdBy,
      'createdAt': Timestamp.fromDate(createdAt),
      'dayMode': dayMode,
      'familyPassword': familyPassword ?? 'password123',
      'childDayModes': childDayModes,
    };
  }

  factory FamilyModel.fromEntity(FamilyEntity entity) {
    return FamilyModel(
      id: entity.id,
      name: entity.name,
      code: entity.code,
      createdBy: entity.createdBy,
      createdAt: entity.createdAt,
      dayMode: entity.dayMode,
      familyPassword: entity.familyPassword,
      childDayModes: entity.childDayModes,
    );
  }
}
