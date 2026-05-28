import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthState {
  const AuthState({
    required this.isLoggedIn,
    this.email = '',
    this.rememberLogin = true,
  });

  final bool isLoggedIn;
  final String email;
  final bool rememberLogin;

  AuthState copyWith({bool? isLoggedIn, String? email, bool? rememberLogin}) {
    return AuthState(
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      email: email ?? this.email,
      rememberLogin: rememberLogin ?? this.rememberLogin,
    );
  }
}

class AuthController extends StateNotifier<AuthState> {
  AuthController() : super(const AuthState(isLoggedIn: false)) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool('rememberLogin') ?? true;
    final email = prefs.getString('email') ?? '';
    state = AuthState(
      isLoggedIn: remember && email.isNotEmpty,
      email: email,
      rememberLogin: remember,
    );
  }

  Future<void> login(String email, bool remember) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('rememberLogin', remember);
    await prefs.setString('email', email);
    state = AuthState(isLoggedIn: true, email: email, rememberLogin: remember);
  }

  Future<void> register(String email, bool remember) => login(email, remember);

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    if (!state.rememberLogin) {
      await prefs.remove('email');
    }
    state = state.copyWith(isLoggedIn: false);
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(),
);
