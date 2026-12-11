import 'dart:async';

/// Emite [first()] al suscribirse y luego todos los eventos de [rest].
///
/// Se usa en lugar de un generador `async*` porque éste, al pausarse la
/// suscripción (Riverpod pausa providers sin oyentes activos), deja eventos
/// del stream interno sin entregar.
Stream<T> startWith<T>(T Function() first, Stream<T> rest) {
  StreamSubscription<T>? sub;
  late final StreamController<T> controller;
  controller = StreamController<T>(
    onListen: () {
      controller.add(first());
      sub = rest.listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
      );
    },
    onPause: () => sub?.pause(),
    onResume: () => sub?.resume(),
    onCancel: () => sub?.cancel(),
  );
  return controller.stream;
}
