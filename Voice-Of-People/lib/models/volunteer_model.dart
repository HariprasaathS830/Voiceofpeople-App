import 'package:cloud_firestore/cloud_firestore.dart';

class VolunteerModel {
  final String id; // TVK-TN-<PINCODE_LAST3>-<SEQ>
  final String name;
  final String phone;
  final String pincode;
  final String area;
  final double? latitude;
  final double? longitude;
  final bool isOnline;
  final bool isActive; // Admin can activate/deactivate
  final DateTime createdAt;
  final DateTime updatedAt;

  // Performance metrics
  final int totalAssignedIssues;
  final int completedIssues;
  final int verifiedTrueCount;
  final int verifiedFalseCount;
  final DateTime? lastActiveAt;

  VolunteerModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.pincode,
    required this.area,
    this.latitude,
    this.longitude,
    this.isOnline = false,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.totalAssignedIssues = 0,
    this.completedIssues = 0,
    this.verifiedTrueCount = 0,
    this.verifiedFalseCount = 0,
    this.lastActiveAt,
  });

  // Generate volunteer ID
  static String generateVolunteerId(String pincode, int sequence) {
    final last3 = pincode.length >= 3 ? pincode.substring(pincode.length - 3) : pincode.padLeft(3, '0');
    return 'TVK-TN-$last3-${sequence.toString().padLeft(4, '0')}';
  }

  // Convert to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'pincode': pincode,
      'area': area,
      'latitude': latitude,
      'longitude': longitude,
      'isOnline': isOnline,
      'isActive': isActive,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'totalAssignedIssues': totalAssignedIssues,
      'completedIssues': completedIssues,
      'verifiedTrueCount': verifiedTrueCount,
      'verifiedFalseCount': verifiedFalseCount,
      'lastActiveAt': lastActiveAt != null ? Timestamp.fromDate(lastActiveAt!) : null,
    };
  }

  // Create from Firestore map
  factory VolunteerModel.fromMap(Map<String, dynamic> map) {
    return VolunteerModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      phone: map['phone'] ?? '',
      pincode: map['pincode'] ?? '',
      area: map['area'] ?? '',
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      isOnline: map['isOnline'] ?? false,
      isActive: map['isActive'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalAssignedIssues: map['totalAssignedIssues'] ?? 0,
      completedIssues: map['completedIssues'] ?? 0,
      verifiedTrueCount: map['verifiedTrueCount'] ?? 0,
      verifiedFalseCount: map['verifiedFalseCount'] ?? 0,
      lastActiveAt: map['lastActiveAt'] != null ? (map['lastActiveAt'] as Timestamp).toDate() : null,
    );
  }

  // Copy with method
  VolunteerModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? pincode,
    String? area,
    double? latitude,
    double? longitude,
    bool? isOnline,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? totalAssignedIssues,
    int? completedIssues,
    int? verifiedTrueCount,
    int? verifiedFalseCount,
    DateTime? lastActiveAt,
  }) {
    return VolunteerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      pincode: pincode ?? this.pincode,
      area: area ?? this.area,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isOnline: isOnline ?? this.isOnline,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      totalAssignedIssues: totalAssignedIssues ?? this.totalAssignedIssues,
      completedIssues: completedIssues ?? this.completedIssues,
      verifiedTrueCount: verifiedTrueCount ?? this.verifiedTrueCount,
      verifiedFalseCount: verifiedFalseCount ?? this.verifiedFalseCount,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
    );
  }

  // Calculate success rate
  double get successRate {
    if (totalAssignedIssues == 0) return 0.0;
    return (completedIssues / totalAssignedIssues) * 100;
  }

  // Get active issues count
  int get activeIssuesCount {
    return totalAssignedIssues - completedIssues;
  }
}
