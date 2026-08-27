import 'dart:async';

import 'package:flutter/widgets.dart';

import 'lumi_state.dart';

class LumiController extends ChangeNotifier {
  LumiState _state = LumiState.idle;
  Timer? _returnToIdleTimer;
  int _revision = 0;
  bool _isDisposed = false;

  LumiState get state => _state;

  /// Muda também quando a mesma reação é solicitada novamente.
  int get revision => _revision;

  /// Exemplo: `LumiControllerScope.of(context).react(LumiState.happy);`
  void react(LumiState nextState, {Duration? duration}) {
    if (_isDisposed) return;

    _returnToIdleTimer?.cancel();
    _state = nextState;
    _revision++;
    notifyListeners();

    if (nextState == LumiState.idle) return;
    final reactionRevision = _revision;
    _returnToIdleTimer = Timer(
      duration ?? nextState.reactionDuration,
      () => completeReaction(reactionRevision),
    );
  }

  /// Pode ser chamado futuramente por um evento de término emitido pelo Rive.
  void completeReaction([int? reactionRevision]) {
    if (_isDisposed || _state == LumiState.idle) return;
    if (reactionRevision != null && reactionRevision != _revision) return;

    _returnToIdleTimer?.cancel();
    _returnToIdleTimer = null;
    _state = LumiState.idle;
    _revision++;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _returnToIdleTimer?.cancel();
    super.dispose();
  }
}

class LumiControllerScope extends InheritedNotifier<LumiController> {
  const LumiControllerScope({
    required LumiController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static LumiController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'Nenhum LumiControllerScope foi encontrado.');
    return controller!;
  }

  static LumiController? maybeOf(BuildContext context) {
    return context
        .getInheritedWidgetOfExactType<LumiControllerScope>()
        ?.notifier;
  }
}
