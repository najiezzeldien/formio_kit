import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

/// Scoped lifecycle manager that eagerly activates Flutter's accessibility and
/// Web/WebAssembly DOM `ARIA` semantics tree while [enabled] is `true`, and
/// disposes its [SemanticsHandle] cleanly when disabled or unmounted.
///
/// On Flutter Web (`CanvasKit` and `Skwasm` `--wasm`), Flutter defers building
/// `<flt-semantics>` DOM nodes behind a hidden `<flt-semantics-placeholder>`
/// trigger until a screen reader or user activates it. Wrapping a form or root
/// application in [FormioSemanticsScope] (or setting `FormioForm.eagerSemantics`
/// to `true`) exposes the complete semantic tree from frame zero for assistive
/// technologies, AI browser agents, and E2E automation suites, with zero memory
/// retention after disposal and zero overhead when [enabled] is `false`.
class FormioSemanticsScope extends StatefulWidget {
  /// Creates a scoped semantics handle controller around [child].
  const FormioSemanticsScope({
    required this.enabled,
    required this.child,
    super.key,
  });

  /// Whether an active [SemanticsHandle] should be held for this subtree.
  ///
  /// When `false`, no [SemanticsHandle] is allocated and [child] renders with
  /// zero overhead. Toggling from `true` to `false` immediately disposes the
  /// active handle.
  final bool enabled;

  /// Descendant widget subtree.
  final Widget child;

  static const Set<String> _truthyTokens = <String>{'1', 'true', 'yes', 'on'};
  static const List<String> _queryKeys = <String>['a11y', 'semantics'];

  /// Inspects [uri] (defaulting to [Uri.base]) and returns `true` when either
  /// the URL query string (`?a11y=1`, `?semantics=true`) or a hash-routed
  /// fragment query (`/#/?a11y=1`) requests eager semantics activation.
  ///
  /// Safe to call on all 6 Flutter platforms (`Android`, `iOS`, `Web`, `macOS`,
  /// `Windows`, `Linux`) with zero platform-specific imports.
  static bool isRequestedByUri([Uri? uri]) {
    try {
      final target = uri ?? Uri.base;
      if (_matchesParams(target.queryParameters)) {
        return true;
      }
      final fragment = target.fragment;
      final qIndex = fragment.indexOf('?');
      if (qIndex >= 0 && qIndex + 1 < fragment.length) {
        final fragmentParams = Uri.splitQueryString(
          fragment.substring(qIndex + 1),
        );
        if (_matchesParams(fragmentParams)) {
          return true;
        }
      }
    } on Object {
      return false;
    }
    return false;
  }

  static bool _matchesParams(Map<String, String> params) {
    if (params.isEmpty) return false;
    for (final key in _queryKeys) {
      final direct = params[key];
      if (direct != null &&
          _truthyTokens.contains(direct.trim().toLowerCase())) {
        return true;
      }
    }
    for (final entry in params.entries) {
      final k = entry.key.trim().toLowerCase();
      if (_queryKeys.contains(k) &&
          _truthyTokens.contains(entry.value.trim().toLowerCase())) {
        return true;
      }
    }
    return false;
  }

  @override
  State<FormioSemanticsScope> createState() => _FormioSemanticsScopeState();
}

class _FormioSemanticsScopeState extends State<FormioSemanticsScope> {
  SemanticsHandle? _handle;

  @override
  void initState() {
    super.initState();
    _syncHandle();
  }

  @override
  void didUpdateWidget(covariant FormioSemanticsScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) {
      _syncHandle();
    }
  }

  void _syncHandle() {
    if (widget.enabled) {
      _handle ??= WidgetsBinding.instance.ensureSemantics();
    } else {
      _handle?.dispose();
      _handle = null;
    }
  }

  @override
  void dispose() {
    _handle?.dispose();
    _handle = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
