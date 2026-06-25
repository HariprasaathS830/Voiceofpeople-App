import 'package:cloud_firestore/cloud_firestore.dart';

enum IssueCategory {
  infrastructure,
  water,
  electricity,
  sanitation,
  safety,
  health,
  education,
}

enum IssueStatus {
  submitted,
  underReview,
  assigned,
  inProgress,
  resolved,
  acknowledged,
}

enum IssueActionability {
  actionable,
  conditionallyActionable,
  nonActionable,
}

enum VerificationResult {
  verified,
  notObserved,
  pending,
}

class IssueModel {
  final String id;
  final String title;
  final IssueCategory category;
  final String description;
  final List<String> mediaUrls; // Photo/Video URLs
  final DateTime createdAt;
  final String candidateId;
  final String candidateName;
  final String candidatePhone;
  final double latitude;
  final double longitude;
  final String address;

  // Status tracking
  final IssueStatus status;
  final IssueActionability actionability;

  // Volunteer assignment
  final String? assignedVolunteerId;
  final String? assignedVolunteerName;
  final DateTime? assignedAt;
  final DateTime? acceptedAt;

  // Verification
  final VerificationResult verificationResult;
  final String? verificationNote;
  final List<String>? verificationMediaUrls;
  final DateTime? verifiedAt;

  // AI classification
  final String? aiClassificationReason;
  final String? aiSuggestions;

  // Timestamps
  final DateTime? resolvedAt;
  final DateTime updatedAt;

  IssueModel({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    this.mediaUrls = const [],
    required this.createdAt,
    required this.candidateId,
    required this.candidateName,
    required this.candidatePhone,
    required this.latitude,
    required this.longitude,
    required this.address,
    this.status = IssueStatus.submitted,
    this.actionability = IssueActionability.actionable,
    this.assignedVolunteerId,
    this.assignedVolunteerName,
    this.assignedAt,
    this.acceptedAt,
    this.verificationResult = VerificationResult.pending,
    this.verificationNote,
    this.verificationMediaUrls,
    this.verifiedAt,
    this.aiClassificationReason,
    this.aiSuggestions,
    this.resolvedAt,
    required this.updatedAt,
  });

  // Convert to Firestore map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category.name,
      'description': description,
      'mediaUrls': mediaUrls,
      'createdAt': Timestamp.fromDate(createdAt),
      'candidateId': candidateId,
      'candidateName': candidateName,
      'candidatePhone': candidatePhone,
      'latitude': latitude,
      'longitude': longitude,
      'address': address,
      'status': status.name,
      'actionability': actionability.name,
      'assignedVolunteerId': assignedVolunteerId,
      'assignedVolunteerName': assignedVolunteerName,
      'assignedAt': assignedAt != null ? Timestamp.fromDate(assignedAt!) : null,
      'acceptedAt': acceptedAt != null ? Timestamp.fromDate(acceptedAt!) : null,
      'verificationResult': verificationResult.name,
      'verificationNote': verificationNote,
      'verificationMediaUrls': verificationMediaUrls,
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'aiClassificationReason': aiClassificationReason,
      'aiSuggestions': aiSuggestions,
      'resolvedAt': resolvedAt != null ? Timestamp.fromDate(resolvedAt!) : null,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  // Create from Firestore map
  factory IssueModel.fromMap(Map<String, dynamic> map) {
    return IssueModel(
      id: map['id'] ?? '',
      title: map['title'] ?? '',
      category: IssueCategory.values.firstWhere(
        (e) => e.name == map['category'],
        orElse: () => IssueCategory.infrastructure,
      ),
      description: map['description'] ?? '',
      mediaUrls: List<String>.from(map['mediaUrls'] ?? []),
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      candidateId: map['candidateId'] ?? '',
      candidateName: map['candidateName'] ?? '',
      candidatePhone: map['candidatePhone'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      address: map['address'] ?? '',
      status: IssueStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => IssueStatus.submitted,
      ),
      actionability: IssueActionability.values.firstWhere(
        (e) => e.name == map['actionability'],
        orElse: () => IssueActionability.actionable,
      ),
      assignedVolunteerId: map['assignedVolunteerId'],
      assignedVolunteerName: map['assignedVolunteerName'],
      assignedAt: map['assignedAt'] != null ? (map['assignedAt'] as Timestamp).toDate() : null,
      acceptedAt: map['acceptedAt'] != null ? (map['acceptedAt'] as Timestamp).toDate() : null,
      verificationResult: VerificationResult.values.firstWhere(
        (e) => e.name == map['verificationResult'],
        orElse: () => VerificationResult.pending,
      ),
      verificationNote: map['verificationNote'],
      verificationMediaUrls: map['verificationMediaUrls'] != null
          ? List<String>.from(map['verificationMediaUrls'])
          : null,
      verifiedAt: map['verifiedAt'] != null ? (map['verifiedAt'] as Timestamp).toDate() : null,
      aiClassificationReason: map['aiClassificationReason'],
      aiSuggestions: map['aiSuggestions'],
      resolvedAt: map['resolvedAt'] != null ? (map['resolvedAt'] as Timestamp).toDate() : null,
      updatedAt: (map['updatedAt'] as Timestamp).toDate(),
    );
  }

  // Copy with method
  IssueModel copyWith({
    String? id,
    String? title,
    IssueCategory? category,
    String? description,
    List<String>? mediaUrls,
    DateTime? createdAt,
    String? candidateId,
    String? candidateName,
    String? candidatePhone,
    double? latitude,
    double? longitude,
    String? address,
    IssueStatus? status,
    IssueActionability? actionability,
    String? assignedVolunteerId,
    String? assignedVolunteerName,
    DateTime? assignedAt,
    DateTime? acceptedAt,
    VerificationResult? verificationResult,
    String? verificationNote,
    List<String>? verificationMediaUrls,
    DateTime? verifiedAt,
    String? aiClassificationReason,
    String? aiSuggestions,
    DateTime? resolvedAt,
    DateTime? updatedAt,
  }) {
    return IssueModel(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      mediaUrls: mediaUrls ?? this.mediaUrls,
      createdAt: createdAt ?? this.createdAt,
      candidateId: candidateId ?? this.candidateId,
      candidateName: candidateName ?? this.candidateName,
      candidatePhone: candidatePhone ?? this.candidatePhone,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      address: address ?? this.address,
      status: status ?? this.status,
      actionability: actionability ?? this.actionability,
      assignedVolunteerId: assignedVolunteerId ?? this.assignedVolunteerId,
      assignedVolunteerName: assignedVolunteerName ?? this.assignedVolunteerName,
      assignedAt: assignedAt ?? this.assignedAt,
      acceptedAt: acceptedAt ?? this.acceptedAt,
      verificationResult: verificationResult ?? this.verificationResult,
      verificationNote: verificationNote ?? this.verificationNote,
      verificationMediaUrls: verificationMediaUrls ?? this.verificationMediaUrls,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      aiClassificationReason: aiClassificationReason ?? this.aiClassificationReason,
      aiSuggestions: aiSuggestions ?? this.aiSuggestions,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Get display name for category
  static String getCategoryDisplayName(IssueCategory category) {
    switch (category) {
      case IssueCategory.infrastructure:
        return 'Infrastructure';
      case IssueCategory.water:
        return 'Water';
      case IssueCategory.electricity:
        return 'Electricity';
      case IssueCategory.sanitation:
        return 'Sanitation';
      case IssueCategory.safety:
        return 'Safety';
      case IssueCategory.health:
        return 'Health';
      case IssueCategory.education:
        return 'Education';
    }
  }

  // Get display name for status
  static String getStatusDisplayName(IssueStatus status) {
    switch (status) {
      case IssueStatus.submitted:
        return 'Submitted';
      case IssueStatus.underReview:
        return 'Under Review';
      case IssueStatus.assigned:
        return 'Assigned';
      case IssueStatus.inProgress:
        return 'In Progress';
      case IssueStatus.resolved:
        return 'Resolved';
      case IssueStatus.acknowledged:
        return 'Acknowledged';
    }
  }
}
