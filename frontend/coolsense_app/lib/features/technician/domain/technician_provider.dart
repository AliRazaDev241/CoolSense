import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/technician_service.dart';
import 'technician_models.dart';

/// Single source of truth for the Technician Management screen: list
/// state, search query, loading/error, and CRUD — mirrors
/// AuthProvider's shape (isLoading/errorMessage + notifyListeners
/// around every async call).
class TechnicianProvider extends ChangeNotifier {
  TechnicianProvider({required TechnicianService technicianService})
      : _service = technicianService;

  final TechnicianService _service;

  List<Technician> _technicians = [];
  String _query = '';

  bool isLoading = false;
  String? errorMessage;

  String get query => _query;

  /// Client-side filter by username, same approach as the existing
  /// member/manager list screens (load once, filter in memory) —
  /// technician lists are small enough that server-side search isn't
  /// needed yet.
  List<Technician> get technicians {
    if (_query.trim().isEmpty) return _technicians;
    final q = _query.toLowerCase();
    return _technicians
        .where((t) => t.username.toLowerCase().contains(q))
        .toList();
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  Future<void> loadTechnicians() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      _technicians = await _service.list();
    } catch (e) {
      errorMessage = _messageFor(e);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createTechnician(CreateTechnicianRequest request) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final created = await _service.create(request);
      _technicians = [..._technicians, created];
      return true;
    } catch (e) {
      errorMessage = _messageFor(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateTechnician(int id, UpdateTechnicianRequest request) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final updated = await _service.update(id, request);
      _technicians = _technicians.map((t) => t.id == id ? updated : t).toList();
      return true;
    } catch (e) {
      errorMessage = _messageFor(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deleteTechnician(int id) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      await _service.delete(id);
      _technicians = _technicians.where((t) => t.id != id).toList();
      return true;
    } catch (e) {
      errorMessage = _messageFor(e);
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  String _messageFor(Object e) => e is ApiException ? e.message : e.toString();
}