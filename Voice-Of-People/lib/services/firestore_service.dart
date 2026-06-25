import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import '../models/issue_model.dart';
import '../models/candidate_model.dart';
import '../models/volunteer_model.dart';

class FirestoreService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Collection references
  static CollectionReference get _issuesCollection => _firestore.collection('issues');
  static CollectionReference get _candidatesCollection => _firestore.collection('candidates');
  static CollectionReference get _volunteersCollection => _firestore.collection('volunteers');

  // ============ CANDIDATE OPERATIONS ============

  /// Create or update candidate
  static Future<void> saveCandidate(CandidateModel candidate) async {
    try {
      await _candidatesCollection.doc(candidate.id).set(candidate.toMap(), SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to save candidate: $e');
    }
  }

  /// Get candidate by ID
  static Future<CandidateModel?> getCandidate(String candidateId) async {
    try {
      final doc = await _candidatesCollection.doc(candidateId).get();
      if (doc.exists) {
        return CandidateModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get candidate: $e');
    }
  }

  /// Get candidate by phone
  static Future<CandidateModel?> getCandidateByPhone(String phone) async {
    try {
      final query = await _candidatesCollection.where('phone', isEqualTo: phone).limit(1).get();
      if (query.docs.isNotEmpty) {
        return CandidateModel.fromMap(query.docs.first.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get candidate by phone: $e');
    }
  }

  /// Get candidate by email
  static Future<CandidateModel?> getCandidateByEmail(String email) async {
    try {
      final query = await _candidatesCollection.where('email', isEqualTo: email.toLowerCase()).limit(1).get();
      if (query.docs.isNotEmpty) {
        return CandidateModel.fromMap(query.docs.first.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get candidate by email: $e');
    }
  }

  // ============ VOLUNTEER OPERATIONS ============

  /// Create or update volunteer
  static Future<void> saveVolunteer(VolunteerModel volunteer) async {
    try {
      await _volunteersCollection.doc(volunteer.id).set(volunteer.toMap(), SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to save volunteer: $e');
    }
  }

  /// Get volunteer by ID
  static Future<VolunteerModel?> getVolunteer(String volunteerId) async {
    try {
      final doc = await _volunteersCollection.doc(volunteerId).get();
      if (doc.exists) {
        return VolunteerModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get volunteer: $e');
    }
  }

  /// Get volunteer by phone
  static Future<VolunteerModel?> getVolunteerByPhone(String phone) async {
    try {
      final query = await _volunteersCollection.where('phone', isEqualTo: phone).limit(1).get();
      if (query.docs.isNotEmpty) {
        return VolunteerModel.fromMap(query.docs.first.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get volunteer by phone: $e');
    }
  }

  /// Update volunteer online status
  static Future<void> updateVolunteerOnlineStatus(String volunteerId, bool isOnline) async {
    try {
      await _volunteersCollection.doc(volunteerId).update({
        'isOnline': isOnline,
        'lastActiveAt': Timestamp.now(),
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to update volunteer status: $e');
    }
  }

  /// Get online volunteers within radius
  static Future<List<VolunteerModel>> getOnlineVolunteersNearby({
    required double latitude,
    required double longitude,
    double radiusKm = 7.0,
  }) async {
    try {
      // Get all online and active volunteers
      final query = await _volunteersCollection
          .where('isOnline', isEqualTo: true)
          .where('isActive', isEqualTo: true)
          .get();

      final volunteers = query.docs
          .map((doc) => VolunteerModel.fromMap(doc.data() as Map<String, dynamic>))
          .toList();

      // Filter by distance
      final nearbyVolunteers = <VolunteerModel>[];
      for (final volunteer in volunteers) {
        if (volunteer.latitude != null && volunteer.longitude != null) {
          final distance = Geolocator.distanceBetween(
            latitude,
            longitude,
            volunteer.latitude!,
            volunteer.longitude!,
          ) / 1000; // Convert to km

          if (distance <= radiusKm) {
            nearbyVolunteers.add(volunteer);
          }
        }
      }

      // Sort by workload (active issues count)
      nearbyVolunteers.sort((a, b) => a.activeIssuesCount.compareTo(b.activeIssuesCount));

      return nearbyVolunteers;
    } catch (e) {
      throw Exception('Failed to get nearby volunteers: $e');
    }
  }

  /// Update volunteer location
  static Future<void> updateVolunteerLocation(String volunteerId, double latitude, double longitude) async {
    try {
      await _volunteersCollection.doc(volunteerId).update({
        'latitude': latitude,
        'longitude': longitude,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to update volunteer location: $e');
    }
  }

  // ============ ISSUE OPERATIONS ============

  /// Create new issue
  static Future<String> createIssue(IssueModel issue) async {
    try {
      final docRef = await _issuesCollection.add(issue.toMap());

      // Update the issue with its ID
      await docRef.update({'id': docRef.id});

      // Update candidate's issue count
      await _candidatesCollection.doc(issue.candidateId).update({
        'totalIssuesReported': FieldValue.increment(1),
        'updatedAt': Timestamp.now(),
      });

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create issue: $e');
    }
  }

  /// Get issue by ID
  static Future<IssueModel?> getIssue(String issueId) async {
    try {
      final doc = await _issuesCollection.doc(issueId).get();
      if (doc.exists) {
        return IssueModel.fromMap(doc.data() as Map<String, dynamic>);
      }
      return null;
    } catch (e) {
      throw Exception('Failed to get issue: $e');
    }
  }

  /// Update issue
  static Future<void> updateIssue(String issueId, Map<String, dynamic> updates) async {
    try {
      updates['updatedAt'] = Timestamp.now();
      await _issuesCollection.doc(issueId).update(updates);
    } catch (e) {
      throw Exception('Failed to update issue: $e');
    }
  }

  /// Assign volunteer to issue
  static Future<void> assignVolunteerToIssue({
    required String issueId,
    required String volunteerId,
    required String volunteerName,
  }) async {
    try {
      await _issuesCollection.doc(issueId).update({
        'assignedVolunteerId': volunteerId,
        'assignedVolunteerName': volunteerName,
        'assignedAt': Timestamp.now(),
        'status': IssueStatus.assigned.name,
        'updatedAt': Timestamp.now(),
      });

      // Update volunteer's assigned count
      await _volunteersCollection.doc(volunteerId).update({
        'totalAssignedIssues': FieldValue.increment(1),
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to assign volunteer: $e');
    }
  }

  /// Volunteer accepts issue
  static Future<void> acceptIssue(String issueId) async {
    try {
      await _issuesCollection.doc(issueId).update({
        'acceptedAt': Timestamp.now(),
        'status': IssueStatus.inProgress.name,
        'updatedAt': Timestamp.now(),
      });
    } catch (e) {
      throw Exception('Failed to accept issue: $e');
    }
  }

  /// Update verification result
  static Future<void> updateVerification({
    required String issueId,
    required VerificationResult result,
    String? note,
    List<String>? mediaUrls,
  }) async {
    try {
      final updates = <String, dynamic>{
        'verificationResult': result.name,
        'verifiedAt': Timestamp.now(),
        'updatedAt': Timestamp.now(),
      };

      if (note != null) updates['verificationNote'] = note;
      if (mediaUrls != null) updates['verificationMediaUrls'] = mediaUrls;

      await _issuesCollection.doc(issueId).update(updates);

      // Get issue to update volunteer stats
      final issue = await getIssue(issueId);
      if (issue != null && issue.assignedVolunteerId != null) {
        final volunteerUpdates = <String, dynamic>{
          'completedIssues': FieldValue.increment(1),
          'updatedAt': Timestamp.now(),
        };

        if (result == VerificationResult.verified) {
          volunteerUpdates['verifiedTrueCount'] = FieldValue.increment(1);
        } else if (result == VerificationResult.notObserved) {
          volunteerUpdates['verifiedFalseCount'] = FieldValue.increment(1);
        }

        await _volunteersCollection.doc(issue.assignedVolunteerId!).update(volunteerUpdates);
      }
    } catch (e) {
      throw Exception('Failed to update verification: $e');
    }
  }

  /// Mark issue as resolved
  static Future<void> resolveIssue(String issueId) async {
    try {
      await _issuesCollection.doc(issueId).update({
        'status': IssueStatus.resolved.name,
        'resolvedAt': Timestamp.now(),
        'updatedAt': Timestamp.now(),
      });

      // Get issue to update candidate stats
      final issue = await getIssue(issueId);
      if (issue != null) {
        await _candidatesCollection.doc(issue.candidateId).update({
          'resolvedIssues': FieldValue.increment(1),
          'updatedAt': Timestamp.now(),
        });
      }
    } catch (e) {
      throw Exception('Failed to resolve issue: $e');
    }
  }

  /// Get issues by candidate ID
  static Stream<List<IssueModel>> getIssuesByCandidate(String candidateId) {
    return _issuesCollection
        .where('candidateId', isEqualTo: candidateId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => IssueModel.fromMap(doc.data() as Map<String, dynamic>))
            .toList());
  }

  /// Get issues by status for candidate
  static Stream<List<IssueModel>> getIssuesByStatus(String candidateId, IssueStatus status) {
    return _issuesCollection
        .where('candidateId', isEqualTo: candidateId)
        .where('status', isEqualTo: status.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => IssueModel.fromMap(doc.data() as Map<String, dynamic>))
            .toList());
  }

  /// Get issues assigned to volunteer
  static Stream<List<IssueModel>> getIssuesForVolunteer(String volunteerId) {
    return _issuesCollection
        .where('assignedVolunteerId', isEqualTo: volunteerId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => IssueModel.fromMap(doc.data() as Map<String, dynamic>))
            .toList());
  }

  /// Get pending issues for volunteer (assigned but not accepted)
  static Stream<List<IssueModel>> getPendingIssuesForVolunteer(String volunteerId) {
    return _issuesCollection
        .where('assignedVolunteerId', isEqualTo: volunteerId)
        .where('status', isEqualTo: IssueStatus.assigned.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => IssueModel.fromMap(doc.data() as Map<String, dynamic>))
            .toList());
  }

  /// Get active issues for volunteer (in progress)
  static Stream<List<IssueModel>> getActiveIssuesForVolunteer(String volunteerId) {
    return _issuesCollection
        .where('assignedVolunteerId', isEqualTo: volunteerId)
        .where('status', isEqualTo: IssueStatus.inProgress.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => IssueModel.fromMap(doc.data() as Map<String, dynamic>))
            .toList());
  }

  /// Get completed issues for volunteer
  static Stream<List<IssueModel>> getCompletedIssuesForVolunteer(String volunteerId) {
    return _issuesCollection
        .where('assignedVolunteerId', isEqualTo: volunteerId)
        .where('status', whereIn: [IssueStatus.resolved.name, IssueStatus.acknowledged.name])
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => IssueModel.fromMap(doc.data() as Map<String, dynamic>))
            .toList());
  }

  /// Get unassigned actionable issues
  static Stream<List<IssueModel>> getUnassignedActionableIssues() {
    return _issuesCollection
        .where('actionability', whereIn: [
          IssueActionability.actionable.name,
          IssueActionability.conditionallyActionable.name,
        ])
        .where('assignedVolunteerId', isNull: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => IssueModel.fromMap(doc.data() as Map<String, dynamic>))
            .toList());
  }
}
