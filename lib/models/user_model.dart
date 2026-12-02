import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String? email;
  final String? altName;
  final String bio;
  final String? photoUrl;
  final String? coverUrl;
  final DateTime? dateOfBirth;
  final List<String> interests;
  final String? country;
  final String? city;
  final bool onboardingCompleted;

  const UserModel({
    required this.uid,
    required this.name,
    this.email,
    this.altName,
    this.bio = '',
    this.photoUrl,
    this.coverUrl,
    this.dateOfBirth,
    this.interests = const [],
    this.country,
    this.city,
    this.onboardingCompleted = false,
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      name: map['name'] ?? '',
      email: map['email'],
      altName: map['altName'],
      bio: map['bio'] ?? '',
      photoUrl: map['photoUrl'],
      coverUrl: map['coverUrl'],
      dateOfBirth: map['dateOfBirth'] is Timestamp
          ? (map['dateOfBirth'] as Timestamp).toDate()
          : null,
      interests: List<String>.from(map['interests'] ?? []),
      country: map['country'],
      city: map['city'],
      onboardingCompleted: map['onboardingCompleted'] ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'uid': uid,
    'name': name,
    'email': email,
    'altName': altName,
    'bio': bio,
    'photoUrl': photoUrl,
    'coverUrl': coverUrl,
    'dateOfBirth': dateOfBirth,
    'interests': interests,
    'country': country,
    'city': city,
    'onboardingCompleted': onboardingCompleted,
  };
}
