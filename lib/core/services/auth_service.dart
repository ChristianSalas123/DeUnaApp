import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Stream para escuchar cambios en el estado de autenticación
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  // Obtener usuario actual
  User? get currentUser => _supabase.auth.currentUser;

  // Registro de usuario con nombre y teléfono
  Future<AuthResponse> registerWithEmailAndPassword(
      String email, String password, String name, String phone) async {
    try {
      final AuthResponse res = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {'name': name},
      );

      final User? user = res.user;
      if (user != null) {
        // Guardar el perfil en la tabla de Supabase (SQL)
        await _supabase.from('users').insert({
          'id': user.id, // Supabase une la tabla users con auth.users
          'name': name,
          'email': email,
          'phone': phone,
          'role': 'client', // Por defecto cliente
        });
      }
      return res;
    } catch (e) {
      print('Error en el registro: $e');
      rethrow;
    }
  }

  // Iniciar sesión
  Future<AuthResponse> signInWithEmailAndPassword(
      String email, String password) async {
    try {
      final AuthResponse res = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return res;
    } catch (e) {
      print('Error en inicio de sesión: $e');
      rethrow;
    }
  }

  // Cerrar sesión
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      print('Error al cerrar sesión: $e');
    }
  }
}
