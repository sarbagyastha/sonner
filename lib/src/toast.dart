import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'models.dart';
import 'toast_controller.dart';

/// Shows toasts from anywhere, without a [BuildContext].
///
/// ```dart
/// toast('Event created');
/// toast.success('Saved', description: 'All changes synced');
/// ```
///
/// Add your own kinds with an extension on [Toast].
const Toast toast = Toast();

/// Shows and dismisses toasts.
///
/// Use the global [toast] unless you need a separate [ToastController].
class const Toast([final ToastController? _controller]) {
  /// The controller holding the toasts.
  ToastController get controller => _controller ?? ToastController.instance;

  /// The toasts showing now, oldest first.
  List<ToastData> get active => controller.active;

  /// The toasts showing now, as a listenable.
  ValueListenable<List<ToastData>> get listenable => controller.listenable;

  /// The most recent toasts, including dismissed ones, oldest first.
  List<ToastData> get history => controller.history;

  /// Shows a neutral toast and returns its id.
  ///
  /// Passing the [id] of a toast that is showing updates it in place, keeping
  /// whatever isn't given. Set [replace] to drop what isn't given instead, such
  /// as the buttons of a loading toast that has finished.
  ///
  /// Tapping the toast calls [onTap] and closes it. In a collapsed stack only
  /// the newest toast can be tapped; tapping the others spreads the stack out.
  ///
  /// [titleWidget] and [descriptionWidget] replace the text, [content] goes
  /// below it and [trailing] after it. Shorthand arguments such as [color],
  /// [style] and [duration] win over the same fields in [options].
  Object call(
    String title, {
    Object? id,
    bool replace = false,
    String? description,
    Widget? titleWidget,
    Widget? descriptionWidget,
    Widget? content,
    Widget? trailing,
    Widget? icon,
    ToastAction? action,
    ToastAction? cancel,
    VoidCallback? onTap,
    Color? color,
    ToastStyle? style,
    Duration? duration,
    bool? persist,
    bool? dismissible,
    bool? showCloseIcon,
    ToastPosition? position,
    String? toasterId,
    ToastOptions? options,
    ValueChanged<ToastClosedReason>? onClosed,
  }) => _show(
    .normal,
    title,
    id: id,
    replace: replace,
    description: description,
    titleWidget: titleWidget,
    descriptionWidget: descriptionWidget,
    content: content,
    trailing: trailing,
    icon: icon,
    action: action,
    cancel: cancel,
    onTap: onTap,
    color: color,
    style: style,
    duration: duration,
    persist: persist,
    dismissible: dismissible,
    showCloseIcon: showCloseIcon,
    position: position,
    toasterId: toasterId,
    options: options,
    onClosed: onClosed,
  );

  /// Shows a toast saying that something worked. See [call].
  Object success(
    String title, {
    Object? id,
    bool replace = false,
    String? description,
    Widget? titleWidget,
    Widget? descriptionWidget,
    Widget? content,
    Widget? trailing,
    Widget? icon,
    ToastAction? action,
    ToastAction? cancel,
    VoidCallback? onTap,
    Color? color,
    ToastStyle? style,
    Duration? duration,
    bool? persist,
    bool? dismissible,
    bool? showCloseIcon,
    ToastPosition? position,
    String? toasterId,
    ToastOptions? options,
    ValueChanged<ToastClosedReason>? onClosed,
  }) => _show(
    .success,
    title,
    id: id,
    replace: replace,
    description: description,
    titleWidget: titleWidget,
    descriptionWidget: descriptionWidget,
    content: content,
    trailing: trailing,
    icon: icon,
    action: action,
    cancel: cancel,
    onTap: onTap,
    color: color,
    style: style,
    duration: duration,
    persist: persist,
    dismissible: dismissible,
    showCloseIcon: showCloseIcon,
    position: position,
    toasterId: toasterId,
    options: options,
    onClosed: onClosed,
  );

  /// Shows a toast with helpful information. See [call].
  Object info(
    String title, {
    Object? id,
    bool replace = false,
    String? description,
    Widget? titleWidget,
    Widget? descriptionWidget,
    Widget? content,
    Widget? trailing,
    Widget? icon,
    ToastAction? action,
    ToastAction? cancel,
    VoidCallback? onTap,
    Color? color,
    ToastStyle? style,
    Duration? duration,
    bool? persist,
    bool? dismissible,
    bool? showCloseIcon,
    ToastPosition? position,
    String? toasterId,
    ToastOptions? options,
    ValueChanged<ToastClosedReason>? onClosed,
  }) => _show(
    .info,
    title,
    id: id,
    replace: replace,
    description: description,
    titleWidget: titleWidget,
    descriptionWidget: descriptionWidget,
    content: content,
    trailing: trailing,
    icon: icon,
    action: action,
    cancel: cancel,
    onTap: onTap,
    color: color,
    style: style,
    duration: duration,
    persist: persist,
    dismissible: dismissible,
    showCloseIcon: showCloseIcon,
    position: position,
    toasterId: toasterId,
    options: options,
    onClosed: onClosed,
  );

  /// Shows a toast about something that needs attention. See [call].
  Object warning(
    String title, {
    Object? id,
    bool replace = false,
    String? description,
    Widget? titleWidget,
    Widget? descriptionWidget,
    Widget? content,
    Widget? trailing,
    Widget? icon,
    ToastAction? action,
    ToastAction? cancel,
    VoidCallback? onTap,
    Color? color,
    ToastStyle? style,
    Duration? duration,
    bool? persist,
    bool? dismissible,
    bool? showCloseIcon,
    ToastPosition? position,
    String? toasterId,
    ToastOptions? options,
    ValueChanged<ToastClosedReason>? onClosed,
  }) => _show(
    .warning,
    title,
    id: id,
    replace: replace,
    description: description,
    titleWidget: titleWidget,
    descriptionWidget: descriptionWidget,
    content: content,
    trailing: trailing,
    icon: icon,
    action: action,
    cancel: cancel,
    onTap: onTap,
    color: color,
    style: style,
    duration: duration,
    persist: persist,
    dismissible: dismissible,
    showCloseIcon: showCloseIcon,
    position: position,
    toasterId: toasterId,
    options: options,
    onClosed: onClosed,
  );

  /// Shows a toast saying that something failed. See [call].
  Object error(
    String title, {
    Object? id,
    bool replace = false,
    String? description,
    Widget? titleWidget,
    Widget? descriptionWidget,
    Widget? content,
    Widget? trailing,
    Widget? icon,
    ToastAction? action,
    ToastAction? cancel,
    VoidCallback? onTap,
    Color? color,
    ToastStyle? style,
    Duration? duration,
    bool? persist,
    bool? dismissible,
    bool? showCloseIcon,
    ToastPosition? position,
    String? toasterId,
    ToastOptions? options,
    ValueChanged<ToastClosedReason>? onClosed,
  }) => _show(
    .error,
    title,
    id: id,
    replace: replace,
    description: description,
    titleWidget: titleWidget,
    descriptionWidget: descriptionWidget,
    content: content,
    trailing: trailing,
    icon: icon,
    action: action,
    cancel: cancel,
    onTap: onTap,
    color: color,
    style: style,
    duration: duration,
    persist: persist,
    dismissible: dismissible,
    showCloseIcon: showCloseIcon,
    position: position,
    toasterId: toasterId,
    options: options,
    onClosed: onClosed,
  );

  /// Shows a toast for work in progress, which stays until updated or
  /// dismissed. See [call].
  ///
  /// Give a [progress] from 0 to 1 to show how far along the work is.
  ///
  /// It can only be swiped away, or show a close button, if [dismissible] is
  /// set to true.
  Object loading(
    String title, {
    Object? id,
    bool replace = false,
    String? description,
    Widget? titleWidget,
    Widget? descriptionWidget,
    Widget? content,
    Widget? trailing,
    Widget? icon,
    ToastAction? action,
    ToastAction? cancel,
    VoidCallback? onTap,
    Color? color,
    ToastStyle? style,
    Duration? duration,
    bool? persist,
    bool? dismissible,
    bool? showCloseIcon,
    ToastPosition? position,
    String? toasterId,
    ToastOptions? options,
    ValueChanged<ToastClosedReason>? onClosed,
    ValueListenable<double>? progress,
  }) => _show(
    .loading,
    title,
    id: id,
    replace: replace,
    description: description,
    titleWidget: titleWidget,
    descriptionWidget: descriptionWidget,
    content: content,
    trailing: trailing,
    icon: icon,
    action: action,
    cancel: cancel,
    onTap: onTap,
    color: color,
    style: style,
    duration: duration,
    persist: persist,
    dismissible: dismissible,
    showCloseIcon: showCloseIcon,
    position: position,
    toasterId: toasterId,
    options: options,
    onClosed: onClosed,
    progress: progress,
  );

  /// Shows a toast built entirely by [builder] and returns its id.
  ///
  /// It keeps the springs, stacking, swiping and timer. Set [surface] to place
  /// it on the standard Material surface.
  ///
  /// The widget is built under the `Toaster`, so it sees the app's theme but
  /// not providers or navigators below the toaster.
  ///
  /// [id] and [replace] update a showing toast, as in [call].
  Object custom(
    ToastWidgetBuilder builder, {
    Object? id,
    bool replace = false,
    bool surface = false,
    String semanticLabel = '',
    ToastPosition? position,
    String? toasterId,
    ToastOptions options = const ToastOptions(),
    ValueChanged<ToastClosedReason>? onClosed,
  }) => controller.show(
    ToastData(
      id: id ?? controller.nextId(),
      title: semanticLabel,
      builder: builder,
      surface: surface,
      position: position,
      toasterId: toasterId,
      options: options,
      onClosed: onClosed,
    ),
    replace: replace,
  );

  /// Shows a loading toast until [future] completes, then turns it into a
  /// success or error toast.
  ///
  /// ```dart
  /// final file = await toast.wait(
  ///   upload(),
  ///   loading: 'Uploading…',
  ///   success: (file) => ToastMessage('${file.name} uploaded'),
  ///   error: (error, stackTrace) => ToastMessage('Upload failed'),
  /// );
  /// ```
  ///
  /// Returns the value of [future], or fails with its error. The error isn't
  /// reported as unhandled if you ignore the result, since the toast shows it.
  /// Leaving out [success] or [error] closes the toast in that case. If the
  /// toast is dismissed before [future] completes, it stays dismissed.
  ///
  /// [action] and [cancel] are shown while loading only. Closing the toast
  /// doesn't stop [future], so cancel the work itself in
  /// [ToastAction.onPressed].
  Future<T> wait<T>(
    Future<T> future, {
    required String loading,
    ToastMessage Function(T value)? success,
    ToastMessage Function(Object error, StackTrace stackTrace)? error,
    String? description,
    ToastAction? action,
    ToastAction? cancel,
    Object? id,
    ToastPosition? position,
    String? toasterId,
    ValueListenable<double>? progress,
    ToastOptions options = const ToastOptions(),
    ValueChanged<ToastClosedReason>? onClosed,
  }) {
    final toastId = controller.show(
      ToastData(
        id: id ?? controller.nextId(),
        type: .loading,
        title: loading,
        description: description,
        action: action,
        cancel: cancel,
        position: position,
        toasterId: toasterId,
        progress: progress,
        options: options,
        onClosed: onClosed,
      ),
      replace: true,
    );

    final serial = controller.find(toastId)?.serial;

    void finish(ToastType type, ToastMessage Function()? build) {
      // Dismissed meanwhile, or its id now belongs to another toast.
      if (controller.find(toastId)?.serial != serial) return;
      if (build == null) return controller.dismiss(toastId);
      final ToastMessage message;
      try {
        message = build();
      } catch (exception, stack) {
        // A broken message must not hide the outcome of the future.
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: exception,
            stack: stack,
            library: 'sonner',
            context: ErrorDescription('while building a toast.wait message'),
          ),
        );
        return controller.dismiss(toastId);
      }
      controller.show(
        ToastData(
          id: toastId,
          type: type,
          title: message.title,
          description: message.description,
          action: message.action,
          cancel: message.cancel,
          onTap: message.onTap,
          position: position,
          toasterId: toasterId,
          options: options.merge(message.options),
          onClosed: onClosed,
        ),
        replace: true,
      );
    }

    return future.then(
      (value) {
        finish(.success, success == null ? null : () => success(value));
        return value;
      },
      onError: (Object e, StackTrace stackTrace) {
        finish(.error, error == null ? null : () => error(e, stackTrace));
        Error.throwWithStackTrace(e, stackTrace);
      },
    )..ignore();
  }

  /// Closes the toast with the given [id].
  void dismiss(Object id) => controller.dismiss(id);

  /// Closes every toast, or only those shown by the toaster [toasterId].
  void dismissAll({String? toasterId}) =>
      controller.dismissAll(toasterId: toasterId);

  Object _show(
    ToastType type,
    String title, {
    Object? id,
    bool replace = false,
    String? description,
    Widget? titleWidget,
    Widget? descriptionWidget,
    Widget? content,
    Widget? trailing,
    Widget? icon,
    ToastAction? action,
    ToastAction? cancel,
    VoidCallback? onTap,
    Color? color,
    ToastStyle? style,
    Duration? duration,
    bool? persist,
    bool? dismissible,
    bool? showCloseIcon,
    ToastPosition? position,
    String? toasterId,
    ToastOptions? options,
    ValueChanged<ToastClosedReason>? onClosed,
    ValueListenable<double>? progress,
  }) => controller.show(
    ToastData(
      id: id ?? controller.nextId(),
      type: type,
      title: title,
      titleWidget: titleWidget,
      description: description,
      descriptionWidget: descriptionWidget,
      content: content,
      trailing: trailing,
      action: action,
      cancel: cancel,
      onTap: onTap,
      position: position,
      toasterId: toasterId,
      progress: progress,
      onClosed: onClosed,
      options: (options ?? const ToastOptions()).merge(
        ToastOptions(
          icon: icon,
          color: color,
          style: style,
          duration: duration,
          persist: persist,
          dismissible: dismissible,
          showCloseIcon: showCloseIcon,
        ),
      ),
    ),
    replace: replace,
    mayGroup: id == null,
  );
}
