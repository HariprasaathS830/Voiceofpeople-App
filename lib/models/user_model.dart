class UserModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String location;
  final bool isVolunteer;
  
  UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.location,
    required this.isVolunteer,
  });
  
  // Convert UserModel to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'email': email.toLowerCase(),
      'phone': phone,
      'location': location,
      'isVolunteer': isVolunteer,
      'createdAt': DateTime.now().toIso8601String(),
    };
  }
  
  // Create UserModel from Firestore Map
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      location: map['location'] ?? '',
      isVolunteer: map['isVolunteer'] ?? false,
    );
  }
  
  // Copy with method for easy updates
  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? location,
    bool? isVolunteer,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      location: location ?? this.location,
      isVolunteer: isVolunteer ?? this.isVolunteer,
    );
  }
}