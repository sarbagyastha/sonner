import 'dart:collection';

import 'package:flutter/foundation.dart';

import 'models.dart';

/// Holds the toasts that are showing and those that have been.
///
/// The global `toast` uses [ToastController.instance]. Create your own to keep
/// toasts separate, for example in tests, and pass it to both `Toaster` and
/// `Toast`:
///
/// ```dart
/// final controller = ToastController();
/// final toast = Toast(controller);
/// Toaster(controller: controller, child: app);
/// ```
class ToastController({
  /// How many toasts [history] remembers.
  final int historyLimit = 100,

  /// Tells the time, so that tests can control it.
  final DateTime Function() clock = DateTime.now,
}) extends ChangeNotifier {
  this : assert(historyLimit >= 0);

  /// The controller behind the global `toast`.
  static final ToastController instance = ToastController();

  final ValueNotifier<List<ToastData>> _active = ValueNotifier(const []);
  final Queue<ToastData> _history = Queue();
  final Map<String?, bool> _groupingDefaults = {};
  var _nextId = 1;
  var _nextSerial = 1;

  /// The toasts showing now, oldest first.
  List<ToastData> get active => _active.value;

  /// The toasts showing now, as a listenable.
  ValueListenable<List<ToastData>> get listenable => _active;

  /// The most recent toasts, including dismissed ones, oldest first.
  List<ToastData> get history => List.unmodifiable(_history);

  /// Returns an id that hasn't been used yet.
  int nextId() => _nextId++;

  /// Returns the showing toast with the given [id].
  ToastData? find(Object id) {
    for (final data in active) {
      if (data.id == id) return data;
    }
    return null;
  }

  /// Sets whether toasts for [toasterId] are grouped when they don't say.
  ///
  /// Called by `Toaster`.
  void setGroupingDefault(String? toasterId, {required bool? enabled}) {
    if (enabled == null) {
      _groupingDefaults.remove(toasterId);
    } else {
      _groupingDefaults[toasterId] = enabled;
    }
  }

  /// Shows [data], or updates the showing toast with the same id.
  ///
  /// When updating, fields that [data] leaves unset keep their values unless
  /// [replace] is true. When [mayGroup] is true and grouping is on, a repeat is
  /// counted on the existing toast. Returns the id of the toast showing it.
  Object show(ToastData data, {bool replace = false, bool mayGroup = false}) {
    if (find(data.id) case final old?) {
      final next = (replace ? data : data.over(old)).stamped(
        serial: old.serial,
        revision: old.revision + 1,
        count: 1,
      );
      _put(next, old);
      return next.id;
    }

    final grouped =
        data.options.groupDuplicates ??
        _groupingDefaults[data.toasterId] ??
        false;
    if (mayGroup && grouped && data.isGroupable) {
      for (final old in active.reversed) {
        if (!data.repeats(old)) continue;
        _put(
          old.stamped(
            serial: old.serial,
            revision: old.revision + 1,
            count: old.count + 1,
          ),
          old,
        );
        return old.id;
      }
    }

    final next = data.stamped(serial: _nextSerial++, revision: 0);
    _history.addLast(next);
    while (_history.length > historyLimit) {
      _history.removeFirst();
    }
    _setActive([...active, next]);
    return next.id;
  }

  void _put(ToastData next, ToastData old) {
    // The history holds the latest version of each toast.
    final updated = [
      for (final item in _history) item.serial == next.serial ? next : item,
    ];
    _history
      ..clear()
      ..addAll(updated);
    _setActive([for (final item in active) identical(item, old) ? next : item]);
  }

  /// Closes the toast with the given [id]. Does nothing if it isn't showing.
  void dismiss(
    Object id, {
    ToastClosedReason reason = ToastClosedReason.dismiss,
  }) {
    final data = find(id);
    if (data == null) return;
    _setActive([
      for (final item in active)
        if (!identical(item, data)) item,
    ]);
    data.onClosed?.call(reason);
  }

  /// Closes every toast, or only those shown by the toaster [toasterId].
  void dismissAll({String? toasterId}) {
    final closing = [
      for (final data in active)
        if (toasterId == null || data.toasterId == toasterId) data,
    ];
    if (closing.isEmpty) return;
    _setActive([
      for (final data in active)
        if (!closing.contains(data)) data,
    ]);
    for (final data in closing) {
      data.onClosed?.call(ToastClosedReason.dismiss);
    }
  }

  /// Forgets every toast and the history, without calling `onClosed`.
  void reset() {
    _history.clear();
    _setActive(const []);
  }

  void _setActive(List<ToastData> value) {
    _active.value = List.unmodifiable(value);
    notifyListeners();
  }

  @override
  void dispose() {
    _active.dispose();
    super.dispose();
  }
}
