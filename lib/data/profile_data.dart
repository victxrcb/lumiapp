import '../models/auth_session.dart';
import '../models/user_profile.dart';

abstract final class ProfileData {
  static const accessPin = '1234';

  static const user = UserProfile(
    name: 'Gustavo Castelo Branco',
    guardianName: 'Victor Castelo Branco',
    age: 7,
    gender: ChildGender.male,
    email: 'victorcastelo12345@gmail.com',
  );

  static const session = AuthSession(profile: user);
}
