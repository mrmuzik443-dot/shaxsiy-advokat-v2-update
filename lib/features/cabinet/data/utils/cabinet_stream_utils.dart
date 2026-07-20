import 'dart:async';

extension CabinetStreamFallback<T> on Stream<T> {
  /// Emits [fallback] when the stream errors so listeners always receive data.
  Stream<T> emitFallbackOnError(T fallback) {
    return transform(
      StreamTransformer<T, T>.fromHandlers(
        handleData: (data, sink) => sink.add(data),
        handleError: (error, stackTrace, sink) => sink.add(fallback),
      ),
    );
  }
}
