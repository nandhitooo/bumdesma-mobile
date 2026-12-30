class AppUser {
  final String nip;
  final String nama;
  final String jabatan;
  final String departemen;
  final String? email;
  final String? photoUrl;
  final bool mustChangePassword;
  // True kalau akun pegawai ini belum punya email pemulihan tercatat di
  // sistem — dipakai untuk mengarahkan ke layar wajib isi email.
  final bool mustAddEmail;

  const AppUser({
    required this.nip,
    required this.nama,
    required this.jabatan,
    required this.departemen,
    this.email,
    this.photoUrl,
    this.mustChangePassword = false,
    this.mustAddEmail = false,
  });

  Map<String, dynamic> toJson() => {
    'nip': nip,
    'nama': nama,
    'jabatan': jabatan,
    'departemen': departemen,
    'email': email,
    'photoUrl': photoUrl,
    'mustChangePassword': mustChangePassword,
    'mustAddEmail': mustAddEmail,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    nip: json['nip'] as String? ?? '',
    nama: json['nama'] as String? ?? '',
    jabatan: json['jabatan'] as String? ?? '-',
    departemen: json['departemen'] as String? ?? '-',
    email: json['email'] as String?,
    photoUrl: (json['photoUrl'] ?? json['photo_url']) as String?,
    mustChangePassword: json['mustChangePassword'] as bool? ?? false,
    mustAddEmail: json['mustAddEmail'] as bool? ?? false,
  );

  AppUser copyWith({
    String? email,
    String? photoUrl,
    bool? mustChangePassword,
    bool? mustAddEmail,
  }) {
    return AppUser(
      nip: nip,
      nama: nama,
      jabatan: jabatan,
      departemen: departemen,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
      mustAddEmail: mustAddEmail ?? this.mustAddEmail,
    );
  }
}
