import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'package:share_tools_core/share_tools_core.dart';

class ToolsController extends ChangeNotifier {
  ToolsController(this._service);

  final SupabaseService _service;

  List<ToolItem> _neighborhoodTools = [];
  List<ToolItem> _myTools = [];
  bool _loadingFeed = false;
  bool _loadingMine = false;
  bool _saving = false;
  String? _error;

  String _searchQuery = '';
  String _selectedCategory = 'All';
  bool _availableOnly = false;

  List<ToolItem> get neighborhoodTools => _neighborhoodTools;
  List<ToolItem> get myTools => _myTools;
  bool get loadingFeed => _loadingFeed;
  bool get loadingMine => _loadingMine;
  bool get saving => _saving;
  String? get error => _error;

  String get searchQuery => _searchQuery;
  String get selectedCategory => _selectedCategory;
  bool get availableOnly => _availableOnly;

  List<ToolItem> get filteredNeighborhoodTools {
    final query = _searchQuery.trim().toLowerCase();
    return _neighborhoodTools.where((tool) {
      if (_selectedCategory != 'All' && tool.category != _selectedCategory) {
        return false;
      }
      if (_availableOnly && !tool.isAvailable) {
        return false;
      }
      if (query.isNotEmpty) {
        final inTitle = tool.title.toLowerCase().contains(query);
        final inDesc = tool.description.toLowerCase().contains(query);
        final inCat = tool.category.toLowerCase().contains(query);
        if (!inTitle && !inDesc && !inCat) return false;
      }
      return true;
    }).toList();
  }

  void setSearchQuery(String value) {
    _searchQuery = value;
    notifyListeners();
  }

  void setSelectedCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setAvailableOnly(bool value) {
    _availableOnly = value;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = 'All';
    _availableOnly = false;
    notifyListeners();
  }

  void reset() {
    _neighborhoodTools = [];
    _myTools = [];
    _error = null;
    _searchQuery = '';
    _selectedCategory = 'All';
    _availableOnly = false;
    notifyListeners();
  }

  Future<void> loadAll(UserProfile profile) async {
    await Future.wait([
      loadNeighborhoodTools(profile.neighborhoodNormalized),
      loadMyTools(profile.id),
    ]);
  }

  Future<void> loadNeighborhoodTools(String neighborhoodNormalized) async {
    _loadingFeed = true;
    _error = null;
    notifyListeners();
    try {
      _neighborhoodTools = await _service.fetchNeighborhoodTools(
        neighborhoodNormalized: neighborhoodNormalized,
      );
    } catch (e) {
      _error = formatAppError(e);
    } finally {
      _loadingFeed = false;
      notifyListeners();
    }
  }

  Future<void> loadMyTools(String ownerId) async {
    _loadingMine = true;
    _error = null;
    notifyListeners();
    try {
      _myTools = await _service.fetchMyTools(ownerId);
    } catch (e) {
      _error = formatAppError(e);
    } finally {
      _loadingMine = false;
      notifyListeners();
    }
  }

  Future<bool> createTool({
    required UserProfile owner,
    required String title,
    required String description,
    required String category,
    required String condition,
    required int maxBorrowDays,
    XFile? imageFile,
  }) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final created = await _service.createTool(
        owner: owner,
        title: title,
        description: description,
        category: category,
        condition: condition,
        maxBorrowDays: maxBorrowDays,
        imageFile: imageFile,
      );
      _myTools = [created, ..._myTools];
      _neighborhoodTools = [created, ..._neighborhoodTools];
      return true;
    } catch (e) {
      _error = formatAppError(e);
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<bool> updateTool({
    required ToolItem existing,
    required String title,
    required String description,
    required String category,
    required String condition,
    required int maxBorrowDays,
    XFile? newImageFile,
    bool removeImage = false,
  }) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      final updated = await _service.updateTool(
        existing: existing,
        title: title,
        description: description,
        category: category,
        condition: condition,
        maxBorrowDays: maxBorrowDays,
        newImageFile: newImageFile,
        removeImage: removeImage,
      );
      _myTools = _myTools.map((t) => t.id == updated.id ? updated : t).toList();
      _neighborhoodTools = _neighborhoodTools
          .map((t) => t.id == updated.id ? updated : t)
          .toList();
      return true;
    } catch (e) {
      _error = formatAppError(e);
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  Future<bool> deleteTool(ToolItem tool) async {
    _saving = true;
    _error = null;
    notifyListeners();
    try {
      await _service.deleteTool(tool);
      _myTools = _myTools.where((t) => t.id != tool.id).toList();
      _neighborhoodTools =
          _neighborhoodTools.where((t) => t.id != tool.id).toList();
      return true;
    } catch (e) {
      _error = formatAppError(e);
      return false;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }

  ToolItem? findById(String id) {
    for (final tool in _neighborhoodTools) {
      if (tool.id == id) return tool;
    }
    for (final tool in _myTools) {
      if (tool.id == id) return tool;
    }
    return null;
  }
}
