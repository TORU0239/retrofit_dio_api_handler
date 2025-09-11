import 'package:flutter/material.dart';

Widget buildSnapshot<T>({
  required AsyncSnapshot<T> snapshot,
  required Widget Function(T data) dataBuilder,
  Widget? loading,
  Widget? empty,
  Widget Function(Object error, StackTrace? st)? errorBuilder,
  bool Function(T data)? isEmpty,
}) {
  if (snapshot.connectionState == ConnectionState.waiting) {
    return loading ?? const Center(child: CircularProgressIndicator());
  }

  if (snapshot.hasError) {
    final err = snapshot.error!;
    final st = snapshot.stackTrace;

    if (errorBuilder != null) return errorBuilder(err, st);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Error: $err',
          style: const TextStyle(color: Colors.red),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  final data = snapshot.data;
  if (data == null) {
    return empty ?? const Center(child: Text('No data.'));
  }

  final isEmptyfn = isEmpty ?? _defaultIsEmpty<T>;
  if (isEmptyfn(data)) {
    return empty ?? const Center(child: Text('No data.'));
  }

  return dataBuilder(data);
}

bool _defaultIsEmpty<T>(T data) {
  if (data is Iterable) return data.isEmpty;
  if (data is Map) return data.isEmpty;
  if (data is String) return data.isEmpty;
  return false; // treat other types as non-empty by default
}
