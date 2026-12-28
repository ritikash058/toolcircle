import 'package:flutter/foundation.dart';

import 'package:share_tools_core/share_tools_core.dart';

class RequestsController extends ChangeNotifier {
  RequestsController(this._service);

  final SupabaseService _service;

  List<BorrowRequest> _incoming = [];
  List<BorrowRequest> _outgoing = [];
  bool _loading = false;
  String? _busyRequestId;
  bool _submittingBorrow = false;
  String? _error;

  List<BorrowRequest> get incoming => _incoming;
  List<BorrowRequest> get outgoing => _outgoing;
  bool get loading => _loading;
  String? get busyRequestId => _busyRequestId;
  bool get submittingBorrow => _submittingBorrow;
  String? get error => _error;

  int get pendingIncomingCount =>
      _incoming.where((r) => r.status == BorrowStatus.pending).length;

  int get activeLoansCount =>
      _incoming.where((r) => r.status == BorrowStatus.approved).length;

  int get activeBorrowedByMeCount =>
      _outgoing.where((r) => r.status == BorrowStatus.approved).length;

  int get attentionBadgeCount =>
      _incoming.where((r) => r.status == BorrowStatus.pending).length +
      _incoming.where((r) => r.isOverdue).length;

  BorrowRequest? activeRequestForTool(String toolId) {
    for (final req in _outgoing) {
      if (req.toolId == toolId &&
          (req.status == BorrowStatus.pending ||
              req.status == BorrowStatus.approved)) {
        return req;
      }
    }
    return null;
  }

  void reset() {
    _incoming = [];
    _outgoing = [];
    _error = null;
    _busyRequestId = null;
    notifyListeners();
  }

  Future<void> loadAll(String userId) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _service.fetchIncomingRequests(userId),
        _service.fetchOutgoingRequests(userId),
      ]);
      _incoming = results[0];
      _outgoing = results[1];
    } catch (e) {
      _error = formatAppError(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> requestToBorrow({
    required String userId,
    required String toolId,
    required int requestedDays,
    String? note,
  }) async {
    _submittingBorrow = true;
    _error = null;
    notifyListeners();
    try {
      await _service.createBorrowRequest(
        toolId: toolId,
        requestedDays: requestedDays,
        note: note,
      );
      await loadAll(userId);
      return true;
    } catch (e) {
      _error = formatAppError(e);
      return false;
    } finally {
      _submittingBorrow = false;
      notifyListeners();
    }
  }

  Future<bool> approve({
    required String userId,
    required String requestId,
  }) {
    return _performAction(
      userId: userId,
      requestId: requestId,
      action: () => _service.approveBorrowRequest(requestId),
    );
  }

  Future<bool> decline({
    required String userId,
    required String requestId,
  }) {
    return _performAction(
      userId: userId,
      requestId: requestId,
      action: () => _service.declineBorrowRequest(requestId),
    );
  }

  Future<bool> cancel({
    required String userId,
    required String requestId,
  }) {
    return _performAction(
      userId: userId,
      requestId: requestId,
      action: () => _service.cancelBorrowRequest(requestId),
    );
  }

  Future<bool> markReturned({
    required String userId,
    required String requestId,
  }) {
    return _performAction(
      userId: userId,
      requestId: requestId,
      action: () => _service.markToolReturned(requestId),
    );
  }

  Future<bool> _performAction({
    required String userId,
    required String requestId,
    required Future<void> Function() action,
  }) async {
    _busyRequestId = requestId;
    _error = null;
    notifyListeners();
    try {
      await action();
      await loadAll(userId);
      return true;
    } catch (e) {
      _error = formatAppError(e);
      return false;
    } finally {
      _busyRequestId = null;
      notifyListeners();
    }
  }
}
