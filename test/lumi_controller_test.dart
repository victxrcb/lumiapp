import 'package:flutter_test/flutter_test.dart';

import 'package:lumi/widgets/lumi/lumi_controller.dart';
import 'package:lumi/widgets/lumi/lumi_state.dart';

void main() {
  test('reação retorna automaticamente para idle', () async {
    final controller = LumiController();
    addTearDown(controller.dispose);

    controller.react(LumiState.sad, duration: const Duration(milliseconds: 20));
    expect(controller.state, LumiState.sad);

    await Future<void>.delayed(const Duration(milliseconds: 35));
    expect(controller.state, LumiState.idle);
  });

  test('reação mais recente substitui a anterior', () async {
    final controller = LumiController();
    addTearDown(controller.dispose);

    controller.react(LumiState.sad, duration: const Duration(milliseconds: 20));
    controller.react(
      LumiState.sleepy,
      duration: const Duration(milliseconds: 60),
    );

    await Future<void>.delayed(const Duration(milliseconds: 35));
    expect(controller.state, LumiState.sleepy);

    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(controller.state, LumiState.idle);
  });

  test('a mesma reação pode ser reiniciada', () {
    final controller = LumiController();
    addTearDown(controller.dispose);

    controller.react(LumiState.happy);
    final firstRevision = controller.revision;
    controller.react(LumiState.happy);

    expect(controller.state, LumiState.happy);
    expect(controller.revision, greaterThan(firstRevision));
  });
}
