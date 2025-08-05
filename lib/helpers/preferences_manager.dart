import 'package:shared_preferences/shared_preferences.dart';

class PreferencesManager {
  static SharedPreferences? sharedPreferences;

  static setupSharedPreferences() async {
    sharedPreferences = await SharedPreferences.getInstance();
  }

  static void setLoggedIn(bool isLoggedIn) {
    sharedPreferences?.setBool('isLoggedIn', isLoggedIn);
  }

  static bool isLoggedIn() {
    return sharedPreferences?.getBool('isLoggedIn') ?? false;
  }

  static void setLoggedInUserId(String userId) {
    sharedPreferences?.setString('loggedInUserId', userId);
  }

  static String? getLoggedInUserId() {
    return sharedPreferences?.getString('loggedInUserId');
  }

  static void setUserName(String userName) {
    sharedPreferences?.setString('loggedInUserName', userName);
  }

  static loggedInUserName() {
    return sharedPreferences?.getString('loggedInUserName');
  }

  static bool isAdminUser() {
    return sharedPreferences?.getBool('isAdminUser') ?? false;
  }

  static clearSharedPreferences() async {
    if (sharedPreferences != null) {
      await sharedPreferences?.clear();
    }
  }
}
