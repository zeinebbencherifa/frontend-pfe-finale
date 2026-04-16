import 'package:flutter/material.dart';
import '../utils/token_storage.dart';

class DashboardViewModel extends ChangeNotifier {
  Future<void> logout() async {
    await TokenStorage.clear();
  }
}