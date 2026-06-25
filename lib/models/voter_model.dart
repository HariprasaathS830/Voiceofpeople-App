class Voter {
  final int? id;
  final String? voterId;
  final String name;
  final String? guardianName;
  final String? relation;
  final int? age;
  final String? gender;
  final String? houseNumber;
  final String? constituencyNo;
  final String? constituencyName;
  final String? sectionNo;
  final String? serialNo;
  final int? page;

  Voter({
    this.id,
    this.voterId,
    required this.name,
    this.guardianName,
    this.relation,
    this.age,
    this.gender,
    this.houseNumber,
    this.constituencyNo,
    this.constituencyName,
    this.sectionNo,
    this.serialNo,
    this.page,
  });

  factory Voter.fromJson(Map<String, dynamic> json) {
    // Handle age conversion from double to int
    int? ageValue;
    if (json['age'] != null) {
      if (json['age'] is double) {
        ageValue = (json['age'] as double).toInt();
      } else if (json['age'] is int) {
        ageValue = json['age'] as int;
      }
    }

    // Handle page conversion from double to int
    int? pageValue;
    if (json['page'] != null) {
      if (json['page'] is double) {
        pageValue = (json['page'] as double).toInt();
      } else if (json['page'] is int) {
        pageValue = json['page'] as int;
      }
    }

    return Voter(
      id: json['id'] as int?,
      voterId: json['voter_id'] as String?,
      name: json['name'] as String? ?? 'Unknown',
      guardianName: json['guardian_name'] as String?,
      relation: json['relation'] as String?,
      age: ageValue,
      gender: json['gender'] as String?,
      houseNumber: json['house_number'] as String?,
      constituencyNo: json['constituency_no'] as String?,
      constituencyName: json['constituency_name'] as String?,
      sectionNo: json['section_no'] as String?,
      serialNo: json['serial_no'] as String?,
      page: pageValue,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'voter_id': voterId,
      'name': name,
      'guardian_name': guardianName,
      'relation': relation,
      'age': age,
      'gender': gender,
      'house_number': houseNumber,
      'constituency_no': constituencyNo,
      'constituency_name': constituencyName,
      'section_no': sectionNo,
      'serial_no': serialNo,
      'page': page,
    };
  }

  factory Voter.fromMap(Map<String, dynamic> map) {
    return Voter(
      id: map['id'] as int?,
      voterId: map['voter_id'] as String?,
      name: map['name'] as String? ?? 'Unknown',
      guardianName: map['guardian_name'] as String?,
      relation: map['relation'] as String?,
      age: map['age'] as int?,
      gender: map['gender'] as String?,
      houseNumber: map['house_number'] as String?,
      constituencyNo: map['constituency_no'] as String?,
      constituencyName: map['constituency_name'] as String?,
      sectionNo: map['section_no'] as String?,
      serialNo: map['serial_no'] as String?,
      page: map['page'] as int?,
    );
  }
}