import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/local_storage.dart';
import '../services/api_client.dart';

class AuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final Map<String, dynamic>? user;
  final String? error;

  const AuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.user,
    this.error,
  });

  AuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    Map<String, dynamic>? user,
    String? error,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      user: user ?? this.user,
      error: error ?? this.error,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    _init();
  }

  Future<void> _init() async {
    state = state.copyWith(isLoading: true);
    
    final token = await LocalStorage.getToken();
    final user = LocalStorage.getUser();
    
    if (token != null && user != null) {
      state = state.copyWith(
        isAuthenticated: true,
        user: user,
        isLoading: false,
      );
    } else {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<bool> login(String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      // Backend login
      final tokenData = await ApiClient.postJson('/auth/login', {
        'email': email,
        'password': password,
      });
      final token = tokenData['access_token']?.toString();
      if (token == null || token.isEmpty) throw Exception('Нет токена');

      await LocalStorage.setToken(token);

      final me = await ApiClient.getJson('/auth/me');
      await LocalStorage.setUser(me);

      state = state.copyWith(isAuthenticated: true, user: me, isLoading: false);
      
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<bool> register(String email, String name, String password) async {
    state = state.copyWith(isLoading: true, error: null);
    
    try {
      // Backend register
      final tokenData = await ApiClient.postJson('/auth/register', {
        'email': email,
        'name': name,
        'password': password,
      });
      final token = tokenData['access_token']?.toString();
      if (token == null || token.isEmpty) throw Exception('Нет токена');

      await LocalStorage.setToken(token);

      final me = await ApiClient.getJson('/auth/me');
      await LocalStorage.setUser(me);

      state = state.copyWith(isAuthenticated: true, user: me, isLoading: false);
      
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<void> updateProfile(Map<String, dynamic> updates) async {
    if (state.user == null) return;

    try {
      // Push profile to backend (recalculates targets)
      final updated = await ApiClient.putJson('/user/profile', updates);
      await LocalStorage.setUser(updated);
      state = state.copyWith(user: updated);
    } catch (_) {
      // Fallback: local only
      final updatedUser = {...state.user!, ...updates};
      await LocalStorage.setUser(updatedUser);
      state = state.copyWith(user: updatedUser);
    }
  }

  Future<void> logout() async {
    await LocalStorage.deleteToken();
    await LocalStorage.deleteUser();
    
    state = const AuthState();
  }

  Future<bool> deleteAccount() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      await ApiClient.deleteJson('/user/account');
      await LocalStorage.deleteToken();
      await LocalStorage.deleteUser();
      state = const AuthState();
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }
}

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
