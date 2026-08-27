enum ChildGender {
  female('female', 'Menina'),
  male('male', 'Menino'),
  nonBinary('non_binary', 'Não binário'),
  notInformed('not_informed', 'Prefiro não informar');

  const ChildGender(this.storageValue, this.label);

  final String storageValue;
  final String label;

  static ChildGender parse(Object? value) {
    if (value is ChildGender) return value;
    if (value is! String) return ChildGender.notInformed;

    final normalizedValue = value.trim().toLowerCase();
    for (final gender in ChildGender.values) {
      if (gender.storageValue == normalizedValue) return gender;
    }

    return switch (normalizedValue) {
      'feminino' => ChildGender.female,
      'masculino' => ChildGender.male,
      'não binário' || 'nao binario' || 'nonbinary' => ChildGender.nonBinary,
      _ => ChildGender.notInformed,
    };
  }
}

class UserProfile {
  const UserProfile({
    required this.name,
    required this.guardianName,
    required this.age,
    required this.gender,
    required this.email,
  });

  final String name;
  final String guardianName;
  final int age;
  final ChildGender gender;
  final String email;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final guardianName = json['guardianName'];
    final age = json['age'];
    final email = json['email'];

    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Nome da criança inválido.');
    }
    if (guardianName is! String || guardianName.trim().isEmpty) {
      throw const FormatException('Nome do responsável inválido.');
    }
    if (age is! int || age < 0) {
      throw const FormatException('Idade da criança inválida.');
    }
    if (email is! String || email.trim().isEmpty) {
      throw const FormatException('E-mail inválido.');
    }

    return UserProfile(
      name: name.trim(),
      guardianName: guardianName.trim(),
      age: age,
      gender: ChildGender.parse(json['gender']),
      email: email.trim().toLowerCase(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'guardianName': guardianName,
      'age': age,
      'gender': gender.storageValue,
      'email': email,
    };
  }
}
