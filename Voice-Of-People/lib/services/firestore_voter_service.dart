import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/voter_model.dart';

class FirestoreVoterService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collectionName = 'verified_voters';

  /// Store verified voter in Firestore (only if not already exists)
  /// Uses voterId as document ID to ensure uniqueness
  static Future<bool> storeVerifiedVoter(Voter voter) async {
    try {
      if (voter.voterId == null || voter.voterId!.isEmpty) {
        print('Cannot store voter: Voter ID is null or empty');
        return false;
      }

      final voterId = voter.voterId!.toUpperCase();
      final docRef = _firestore.collection(_collectionName).doc(voterId);

      // Check if voter already exists
      final docSnapshot = await docRef.get();
      
      if (docSnapshot.exists) {
        print('Voter $voterId already exists in Firestore. Skipping storage.');
        return true; // Already stored, so we return true
      }

      // Store new voter with voterId as document ID
      await docRef.set({
        'voterId': voter.voterId,
        'name': voter.name,
        'guardianName': voter.guardianName,
        'relation': voter.relation,
        'age': voter.age,
        'gender': voter.gender,
        'houseNumber': voter.houseNumber,
        'constituencyNo': voter.constituencyNo,
        'constituencyName': voter.constituencyName,
        'sectionNo': voter.sectionNo,
        'serialNo': voter.serialNo,
        'verifiedAt': FieldValue.serverTimestamp(),
      });

      print('Voter $voterId successfully stored in Firestore');
      return true;
    } catch (e) {
      print('Error storing voter in Firestore: $e');
      return false;
    }
  }

  /// Get verified voter by voter ID
  static Future<Voter?> getVerifiedVoter(String voterId) async {
    try {
      if (voterId.isEmpty) {
        return null;
      }

      final voterIdUpper = voterId.toUpperCase();
      final docSnapshot = await _firestore
          .collection(_collectionName)
          .doc(voterIdUpper)
          .get();

      if (!docSnapshot.exists) {
        print('Voter $voterIdUpper not found in Firestore');
        return null;
      }

      final data = docSnapshot.data();
      if (data == null) {
        return null;
      }

      return Voter(
        voterId: data['voterId'],
        name: data['name'],
        guardianName: data['guardianName'],
        relation: data['relation'],
        age: data['age'],
        gender: data['gender'],
        houseNumber: data['houseNumber'],
        constituencyNo: data['constituencyNo'],
        constituencyName: data['constituencyName'],
        sectionNo: data['sectionNo'],
        serialNo: data['serialNo'],
      );
    } catch (e) {
      print('Error getting voter from Firestore: $e');
      return null;
    }
  }

  /// Get all verified voters (for admin purposes)
  static Future<List<Voter>> getAllVerifiedVoters() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .orderBy('verifiedAt', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        return Voter(
          voterId: data['voterId'],
          name: data['name'],
          guardianName: data['guardianName'],
          relation: data['relation'],
          age: data['age'],
          gender: data['gender'],
          houseNumber: data['houseNumber'],
          constituencyNo: data['constituencyNo'],
          constituencyName: data['constituencyName'],
          sectionNo: data['sectionNo'],
          serialNo: data['serialNo'],
        );
      }).toList();
    } catch (e) {
      print('Error getting all voters from Firestore: $e');
      return [];
    }
  }

  /// Check if voter exists by voter ID
  static Future<bool> voterExists(String voterId) async {
    try {
      if (voterId.isEmpty) {
        return false;
      }

      final voterIdUpper = voterId.toUpperCase();
      final docSnapshot = await _firestore
          .collection(_collectionName)
          .doc(voterIdUpper)
          .get();

      return docSnapshot.exists;
    } catch (e) {
      print('Error checking voter existence: $e');
      return false;
    }
  }

  /// Delete verified voter (for admin purposes)
  static Future<bool> deleteVerifiedVoter(String voterId) async {
    try {
      if (voterId.isEmpty) {
        return false;
      }

      final voterIdUpper = voterId.toUpperCase();
      await _firestore
          .collection(_collectionName)
          .doc(voterIdUpper)
          .delete();

      print('Voter $voterIdUpper deleted from Firestore');
      return true;
    } catch (e) {
      print('Error deleting voter from Firestore: $e');
      return false;
    }
  }

  /// Get voter count (for statistics)
  static Future<int> getVerifiedVoterCount() async {
    try {
      final querySnapshot = await _firestore
          .collection(_collectionName)
          .count()
          .get();

      return querySnapshot.count ?? 0;
    } catch (e) {
      print('Error getting voter count: $e');
      return 0;
    }
  }
} 