/// Peran pengguna dalam sistem YUKHADIR!.
enum UserRole {
  mahasiswa,
  dosen;

  /// Label yang ditampilkan di antarmuka pengguna.
  String get displayName => switch (this) {
    UserRole.mahasiswa => 'Mahasiswa',
    UserRole.dosen => 'Dosen',
  };

  /// Nilai string yang dikirim/diterima melalui REST API.
  String get apiValue => name;

  /// Mengonversi nilai string dari API ke enum [UserRole].
  static UserRole fromApi(String value) {
    return switch (value.toLowerCase()) {
      'dosen' => UserRole.dosen,
      _ => UserRole.mahasiswa,
    };
  }
}

/// Representasi data pengguna (Mahasiswa atau Dosen) dari server API.
class User {
  const User({
    required this.id,
    required this.role,
    required this.identifier,
    required this.fullName,
    required this.email,
    required this.studyProgram,
    this.activeSemester,
    this.classGroup,
    this.boundDeviceId,
    required this.hasFaceProfile,
    required this.faceIsLocked,
    this.faceEnrolledAt,
  });

  final String id;
  final UserRole role;

  /// NIM untuk mahasiswa atau NIDN untuk dosen.
  final String identifier;
  final String fullName;
  final String email;
  final String studyProgram;
  final int? activeSemester;
  final String? classGroup;
  final String? boundDeviceId;
  final bool hasFaceProfile;
  final bool faceIsLocked;
  final DateTime? faceEnrolledAt;

  /// Label kode identitas sesuai peran pengguna.
  String get identifierLabel => role == UserRole.mahasiswa ? 'NIM' : 'NIDN';

  User copyWith({
    String? boundDeviceId,
    bool? hasFaceProfile,
    bool? faceIsLocked,
    DateTime? faceEnrolledAt,
  }) {
    return User(
      id: id,
      role: role,
      identifier: identifier,
      fullName: fullName,
      email: email,
      studyProgram: studyProgram,
      activeSemester: activeSemester,
      classGroup: classGroup,
      boundDeviceId: boundDeviceId ?? this.boundDeviceId,
      hasFaceProfile: hasFaceProfile ?? this.hasFaceProfile,
      faceIsLocked: faceIsLocked ?? this.faceIsLocked,
      faceEnrolledAt: faceEnrolledAt ?? this.faceEnrolledAt,
    );
  }
}
