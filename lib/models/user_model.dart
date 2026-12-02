class UserModel {
  final String uid;
  final String name;
  final String? altName;
  final String bio;
  final String? photoUrl;
  final String? coverUrl;

  const UserModel({
    required this.uid,
    required this.name,
    this.altName,
    this.bio = '',
    this.photoUrl,
    this.coverUrl,
  });

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    return UserModel(
      uid: uid,
      name: map['name'] ?? '',
      altName: map['altName'],
      bio: map['bio'] ?? '',
      photoUrl: map['photoUrl'],
      coverUrl: map['coverUrl'],
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'altName': altName,
    'bio': bio,
    'photoUrl': photoUrl,
    'coverUrl': coverUrl,
  };
}
