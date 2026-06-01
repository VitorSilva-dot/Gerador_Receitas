import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../services/database_service.dart';

enum AuthState { idle, loading, authenticated, error }

class AuthProvider extends ChangeNotifier {
  final _db = DatabaseService();

  User? _currentUser;
  AuthState _state = AuthState.idle;
  String _errorMessage = '';

  User? get currentUser => _currentUser;
  AuthState get state => _state;
  String get errorMessage => _errorMessage;
  bool get isAuthenticated => _currentUser != null;
  int? get userId => _currentUser?.id;

  Future<bool> login(String email, String password) async {
    if (email.trim().isEmpty || password.isEmpty) {
      _errorMessage = 'Preencha e-mail e senha.';
      _state = AuthState.error;
      notifyListeners();
      return false;
    }

    _state = AuthState.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final user = await _db.loginUser(email: email, password: password);

      if (user == null) {
        _errorMessage = 'E-mail ou senha incorretos.';
        _state = AuthState.error;
        notifyListeners();
        return false;
      }

      _currentUser = user;
      _state = AuthState.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Erro ao acessar o banco de dados: $e';
      _state = AuthState.error;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register(String name, String email, String password) async {
    if (name.trim().isEmpty || email.trim().isEmpty || password.isEmpty) {
      _errorMessage = 'Preencha todos os campos.';
      _state = AuthState.error;
      notifyListeners();
      return false;
    }

    _state = AuthState.loading;
    _errorMessage = '';
    notifyListeners();

    try {
      final user = await _db.createUser(name: name, email: email, password: password);

      if (user == null) {
        _errorMessage = 'Este e-mail já está cadastrado.';
        _state = AuthState.error;
        notifyListeners();
        return false;
      }

      _currentUser = user;
      _state = AuthState.authenticated;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Erro ao criar conta: $e';
      _state = AuthState.error;
      notifyListeners();
      return false;
    }
  }

  void logout() {
    _currentUser = null;
    _state = AuthState.idle;
    _errorMessage = '';
    notifyListeners();
  }

  void clearError() {
    _errorMessage = '';
    if (_state == AuthState.error) {
      _state = AuthState.idle;
    }
    notifyListeners();
  }
}
