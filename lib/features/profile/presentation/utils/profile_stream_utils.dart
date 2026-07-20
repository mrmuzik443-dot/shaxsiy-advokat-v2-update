import 'package:flutter/material.dart';

bool isProfileStreamLoading(AsyncSnapshot<dynamic> snapshot) {
  return !snapshot.hasData && snapshot.connectionState == ConnectionState.waiting;
}
