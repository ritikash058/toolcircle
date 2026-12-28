import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:share_tools_core/share_tools_core.dart';

class AuthController extends ChangeNotifier {
  AuthController(this._service) {
    _init();
  }

  final SupabaseService _service;
  StreamSubscription<AuthState>? _authSub;

  bool _initializing = true;
  bool _submitting = false;
  bool _loadingNeighborhoods = false;
  UserProfile? _profile;
  String? _error;
  List<String> _existingNeighborhoods = const [];

  bool get isInitializing => _initializing;
  bool get isSubmitting => _submitting;
  bool get isLoadingNeighborhoods => _loadingNeighborhoods;
  bool get isAuthenticated => _service.currentUser != null;
  User? get currentUser => _service.currentUser;
  UserProfile? get profile => _profile;
  String? get error => _error;

  /// Neighborhoods created by real users first (deduplicated case-insensitively),
  /// followed by starter suggestions that aren't already listed.
  List<String> get neighborhoodSuggestions {
    final seen = <String>{};
    final result = <String>[];

    void addUnique(String raw) {
      final trimmed = raw.trim();
      if (trimmed.length < 2) return;
      final key = trimmed.toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
      if (seen.add(key)) {
        result.add(trimmed);
      }
    }

    for (final hood in _existingNeighborhoods) {
      addUnique(hood);
    }
    for (final hood in ToolConstants.sampleNeighborhoods) {
      addUnique(hood);
    }
    return result;
  }

  Future<void> loadNeighborhoods() async {
    _loadingNeighborhoods = true;
    notifyListeners();
    try {
      _existingNeighborhoods = await _service.fetchNeighborhoods();
    } catch (_) {
      // Keep starter suggestions if the RPC is not deployed yet or offline.
    } finally {
      _loadingNeighborhoods = false;
      notifyListeners();
    }
  }

  void _init() {
    _authSub = _service.authStateChanges.listen((state) async {
      final user = state.session?.user;
      if (user == null) {
        _profile = null;
        _initializing = false;
        notifyListeners();
      } else {
        await _loadProfile(user);
      }
    });

    final existingUser = _service.currentUser;
    if (existingUser != null) {
      _loadProfile(existingUser);
    } else {
      _initializing = false;
      notifyListeners();
    }
  }

  Future<void> _loadProfile(User user) async {
    try {
      var fetched = await _service.fetchProfile(user.id);
      if (fetched == null) {
        final meta = user.userMetadata ?? const <String, dynamic>{};
        final fullName = (meta['full_name'] as String?)?.trim();
        final hood = (meta['neighborhood'] as String?)?.trim();
        if (fullName != null &&
            fullName.isNotEmpty &&
            hood != null &&
            hood.isNotEmpty) {
          fetched = await _service.upsertProfile(
            userId: user.id,
            fullName: fullName,
            neighborhood: hood,
          );
        }
      }
      _profile = fetched;
      _error = null;
    } catch (e) {
      _error = formatAppError(e);
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  Future<void> refreshProfile() async {
    final user = _service.currentUser;
    if (user == null) return;
    await _loadProfile(user);
  }

  void clearError() {
    if (_error != null) {
      _error = null;
      notifyListeners();
    }
  }

  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _submitting = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _service.signIn(email: email, password: password);
      if (res.user != null) {
        await _loadProfile(res.user!);
      }
      return true;
    } catch (e) {
      _error = formatAppError(e);
      return false;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  /// Returns a message if registration succeeded but email confirmation is required,
  /// or `null` if user is signed in immediately or registration failed (check [error]).
  Future<({bool success, bool needsEmailConfirmation})> signUp({
    required String email,
    required String password,
    required String fullName,
    required String neighborhood,
    String? contactNote,
  }) async {
    _submitting = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _service.signUp(
        email: email,
        password: password,
        fullName: fullName,
        neighborhood: neighborhood,
        contactNote: contactNote,
      );

      final needsConfirmation = res.session == null;
      if (!needsConfirmation && res.user != null) {
        await _loadProfile(res.user!);
      }
      unawaited(loadNeighborhoods());
      return (success: true, needsEmailConfirmation: needsConfirmation);
    } catch (e) {
      _error = formatAppError(e);
      return (success: false, needsEmailConfirmation: false);
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String neighborhood,
    String? contactNote,
  }) async {
    final user = _service.currentUser;
    if (user == null) return false;

    _submitting = true;
    _error = null;
    notifyListeners();
    try {
      if (_profile == null) {
        _profile = await _service.upsertProfile(
          userId: user.id,
          fullName: fullName,
          neighborhood: neighborhood,
          contactNote: contactNote,
        );
      } else {
        _profile = await _service.updateProfile(
          userId: user.id,
          fullName: fullName,
          neighborhood: neighborhood,
          contactNote: contactNote,
        );
      }
      unawaited(loadNeighborhoods());
      return true;
    } catch (e) {
      _error = formatAppError(e);
      return false;
    } finally {
      _submitting = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _error = null;
    await _service.signOut();
    _profile = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
