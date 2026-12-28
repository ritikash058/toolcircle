import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/borrow_request.dart';
import '../models/tool_item.dart';
import '../models/user_profile.dart';

class SupabaseService {
  SupabaseService(this._client);

  final SupabaseClient _client;

  User? get currentUser => _client.auth.currentUser;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  static const String _toolSelect = '''
    id,
    owner_id,
    title,
    description,
    category,
    condition,
    max_borrow_days,
    neighborhood,
    neighborhood_normalized,
    image_url,
    image_path,
    is_available,
    created_at,
    owner:profiles!owner_id(full_name, contact_note)
  ''';

  static const String _requestSelect = '''
    id,
    tool_id,
    borrower_id,
    owner_id,
    requested_days,
    due_date,
    note,
    status,
    created_at,
    responded_at,
    returned_at,
    tool:tools!tool_id(title, image_url, category),
    borrower:profiles!borrower_id(full_name, contact_note),
    owner:profiles!owner_id(full_name, contact_note)
  ''';

  Future<List<String>> fetchNeighborhoods() async {
    final rows = await _client.rpc('list_neighborhoods');
    if (rows is! List) return const [];
    return rows
        .map((row) {
          if (row is Map<String, dynamic>) {
            return (row['neighborhood'] as String?)?.trim() ?? '';
          }
          return row?.toString().trim() ?? '';
        })
        .where((name) => name.length >= 2)
        .toList();
  }

  // ---------------- Auth & Profiles ----------------

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
    required String neighborhood,
    String? contactNote,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedHood = neighborhood.trim();

    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'full_name': trimmedName,
        'neighborhood': trimmedHood,
      },
    );

    // If email confirmation is disabled, we already have a session and can ensure contactNote is saved.
    if (response.session != null && response.user != null) {
      await upsertProfile(
        userId: response.user!.id,
        fullName: trimmedName,
        neighborhood: trimmedHood,
        contactNote: contactNote,
      );
    }

    return response;
  }

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<UserProfile?> fetchProfile(String userId) async {
    final data = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (data == null) return null;
    return UserProfile.fromJson(data);
  }

  Future<UserProfile> upsertProfile({
    required String userId,
    required String fullName,
    required String neighborhood,
    String? contactNote,
  }) async {
    final cleanedNote =
        (contactNote == null || contactNote.trim().isEmpty) ? null : contactNote.trim();

    final data = await _client
        .from('profiles')
        .upsert({
          'id': userId,
          'full_name': fullName.trim(),
          'neighborhood': neighborhood.trim(),
          'contact_note': cleanedNote,
        })
        .select()
        .single();

    return UserProfile.fromJson(data);
  }

  Future<UserProfile> updateProfile({
    required String userId,
    required String fullName,
    required String neighborhood,
    String? contactNote,
  }) async {
    final cleanedNote =
        (contactNote == null || contactNote.trim().isEmpty) ? null : contactNote.trim();

    final data = await _client
        .from('profiles')
        .update({
          'full_name': fullName.trim(),
          'neighborhood': neighborhood.trim(),
          'contact_note': cleanedNote,
        })
        .eq('id', userId)
        .select()
        .single();

    return UserProfile.fromJson(data);
  }

  // ---------------- Tools ----------------

  Future<List<ToolItem>> fetchNeighborhoodTools({
    required String neighborhoodNormalized,
  }) async {
    final rows = await _client
        .from('tools')
        .select(_toolSelect)
        .eq('neighborhood_normalized', neighborhoodNormalized)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(ToolItem.fromJson)
        .toList();
  }

  Future<List<ToolItem>> fetchMyTools(String ownerId) async {
    final rows = await _client
        .from('tools')
        .select(_toolSelect)
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(ToolItem.fromJson)
        .toList();
  }

  Future<({String url, String path})> uploadToolImage({
    required String ownerId,
    required XFile file,
  }) async {
    final Uint8List bytes = await file.readAsBytes();
    final ext = _extractExtension(file.name, file.mimeType);
    final contentType = _mimeTypeForExtension(ext);
    final path = '$ownerId/${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _client.storage.from(SupabaseConfig.toolImagesBucket).uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: false),
        );

    final publicUrl =
        _client.storage.from(SupabaseConfig.toolImagesBucket).getPublicUrl(path);

    return (url: publicUrl, path: path);
  }

  Future<void> _deleteToolImage(String? path) async {
    if (path == null || path.trim().isEmpty) return;
    try {
      await _client.storage.from(SupabaseConfig.toolImagesBucket).remove([path]);
    } catch (_) {
      // Best-effort cleanup so DB actions are not blocked by stale storage paths.
    }
  }

  Future<ToolItem> createTool({
    required UserProfile owner,
    required String title,
    required String description,
    required String category,
    required String condition,
    required int maxBorrowDays,
    XFile? imageFile,
  }) async {
    String? imageUrl;
    String? imagePath;

    if (imageFile != null) {
      final upload = await uploadToolImage(ownerId: owner.id, file: imageFile);
      imageUrl = upload.url;
      imagePath = upload.path;
    }

    try {
      final data = await _client
          .from('tools')
          .insert({
            'owner_id': owner.id,
            'title': title.trim(),
            'description': description.trim(),
            'category': category,
            'condition': condition,
            'max_borrow_days': maxBorrowDays,
            'neighborhood': owner.neighborhood,
            'image_url': imageUrl,
            'image_path': imagePath,
            'is_available': true,
          })
          .select(_toolSelect)
          .single();

      return ToolItem.fromJson(data);
    } catch (e) {
      await _deleteToolImage(imagePath);
      rethrow;
    }
  }

  Future<ToolItem> updateTool({
    required ToolItem existing,
    required String title,
    required String description,
    required String category,
    required String condition,
    required int maxBorrowDays,
    XFile? newImageFile,
    bool removeImage = false,
  }) async {
    String? imageUrl = existing.imageUrl;
    String? imagePath = existing.imagePath;
    String? oldPathToDelete;

    if (newImageFile != null) {
      final upload =
          await uploadToolImage(ownerId: existing.ownerId, file: newImageFile);
      oldPathToDelete = existing.imagePath;
      imageUrl = upload.url;
      imagePath = upload.path;
    } else if (removeImage && existing.imagePath != null) {
      oldPathToDelete = existing.imagePath;
      imageUrl = null;
      imagePath = null;
    }

    try {
      final data = await _client
          .from('tools')
          .update({
            'title': title.trim(),
            'description': description.trim(),
            'category': category,
            'condition': condition,
            'max_borrow_days': maxBorrowDays,
            'image_url': imageUrl,
            'image_path': imagePath,
          })
          .eq('id', existing.id)
          .select(_toolSelect)
          .single();

      if (oldPathToDelete != null) {
        await _deleteToolImage(oldPathToDelete);
      }

      return ToolItem.fromJson(data);
    } catch (e) {
      if (newImageFile != null) {
        await _deleteToolImage(imagePath);
      }
      rethrow;
    }
  }

  Future<void> deleteTool(ToolItem tool) async {
    await _client.from('tools').delete().eq('id', tool.id);
    await _deleteToolImage(tool.imagePath);
  }

  // ---------------- Borrow Requests ----------------

  Future<List<BorrowRequest>> fetchIncomingRequests(String ownerId) async {
    final rows = await _client
        .from('borrow_requests')
        .select(_requestSelect)
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(BorrowRequest.fromJson)
        .toList();
  }

  Future<List<BorrowRequest>> fetchOutgoingRequests(String borrowerId) async {
    final rows = await _client
        .from('borrow_requests')
        .select(_requestSelect)
        .eq('borrower_id', borrowerId)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(BorrowRequest.fromJson)
        .toList();
  }

  Future<void> createBorrowRequest({
    required String toolId,
    required int requestedDays,
    String? note,
  }) async {
    await _client.rpc('create_borrow_request', params: {
      'p_tool_id': toolId,
      'p_requested_days': requestedDays,
      'p_note': note,
    });
  }

  Future<void> approveBorrowRequest(String requestId) async {
    await _client.rpc('approve_borrow_request', params: {
      'p_request_id': requestId,
    });
  }

  Future<void> declineBorrowRequest(String requestId) async {
    await _client.rpc('decline_borrow_request', params: {
      'p_request_id': requestId,
    });
  }

  Future<void> cancelBorrowRequest(String requestId) async {
    await _client.rpc('cancel_borrow_request', params: {
      'p_request_id': requestId,
    });
  }

  Future<void> markToolReturned(String requestId) async {
    await _client.rpc('mark_tool_returned', params: {
      'p_request_id': requestId,
    });
  }

  String _extractExtension(String fileName, String? mimeType) {
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex != -1 && dotIndex < fileName.length - 1) {
      final raw = fileName.substring(dotIndex + 1).toLowerCase();
      if (raw == 'jpeg') return 'jpg';
      if (['jpg', 'png', 'webp', 'heic'].contains(raw)) return raw;
    }
    switch (mimeType) {
      case 'image/png':
        return 'png';
      case 'image/webp':
        return 'webp';
      case 'image/heic':
        return 'heic';
      default:
        return 'jpg';
    }
  }

  String _mimeTypeForExtension(String ext) {
    switch (ext) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'heic':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }
}
