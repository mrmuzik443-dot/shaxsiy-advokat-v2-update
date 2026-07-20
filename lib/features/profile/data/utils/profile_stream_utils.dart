import 'dart:async';

extension ProfileStreamFallback<T> on Stream<T> {
  Stream<T> emitFallbackOnError(T fallback) {
    return transform(
      StreamTransformer<T, T>.fromHandlers(
        handleData: (data, sink) => sink.add(data),
        handleError: (error, stackTrace, sink) => sink.add(fallback),
      ),
    );
  }
}
