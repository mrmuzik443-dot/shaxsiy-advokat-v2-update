import 'package:flutter/material.dart';

/// Returns true only before the first stream event arrives.
bool isCabinetStreamLoading(AsyncSnapshot<List<dynamic>> snapshot) {
  return !snapshot.hasData &&
      snapshot.connectionState == ConnectionState.waiting;
}

/// Normalizes list snapshots after the first event (including errors).
List<T> cabinetStreamItems<T>(AsyncSnapshot<List<T>> snapshot) {
  if (snapshot.hasData) return snapshot.data!;
  if (snapshot.hasError || snapshot.connectionState == ConnectionState.done) {
    return const [];
  }
  return const [];
}
