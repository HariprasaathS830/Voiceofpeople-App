import 'package:cloud_firestore/cloud_firestore.dart';

class CandidateModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final double? latitude;
  final double? longitude;
  final String? address;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int totalIssuesReported;
  final int resolvedIssues;

  CandidateModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.latitude,
    this.longitude,
    this.address,
    required this.createdAt,
    required this.updatedAt,
    this.totalIssuesReported = 0,
    this.resolvedIssues = 0,
  });

  // Convert to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'totalIssuesReported': totalIssuesReported,
      'resolvedIssues': resolvedIssues,
    };
  }

  // Create from Firestore map
  factory CandidateModel.fromMap(Map<String, dynamic> map) {
    return CandidateModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      latitude: map['latitude']?.toDouble(),
      longitude: map['longitude']?.toDouble(),
      address: map['address'],
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      totalIssuesReported: map['totalIssuesReported'] ?? 0,
      resolvedIssues: map['resolvedIssues'] ?? 0,
    );
  }

  // Copy with method
  CandidateModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    double? latitude,
    double? longitude,
    String? address,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? totalIssuesReported,
    int? resolvedIssues,
  }) {
    return CandidateModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      totalIssuesReported: totalIssuesReported ?? this.totalIssuesReported,
      resolvedIssues: resolvedIssues ?? this.resolvedIssues,
    );
  }
}
