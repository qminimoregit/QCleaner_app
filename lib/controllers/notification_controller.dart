import 'dart:convert';

import 'package:employee/models/notification_model.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationController extends GetxController {
  final RxList<AppNotification> _notifications = <AppNotification>[].obs;
  final RxInt _unreadCount = 0.obs;
  late SharedPreferences _prefs;

  List<AppNotification> get notifications => _notifications;
  int get unreadCount => _unreadCount.value;

  @override
  void onInit() {
    super.onInit();
    _initPreferences();
  }

  Future<void> _initPreferences() async {
    _prefs = await SharedPreferences.getInstance();
    _loadNotifications();
  }

  void _loadNotifications() {
    final jsonList = _prefs.getStringList('notifications') ?? [];
    _notifications.value = jsonList
        .map((json) => AppNotification.fromJson(jsonDecode(json)))
        .toList();
    _updateUnreadCount();
  }

  void _saveNotifications() {
    _prefs.setStringList(
      'notifications',
      _notifications.map((n) => jsonEncode(n.toJson())).toList(),
    );
  }

  void _updateUnreadCount() {
    _unreadCount.value = _notifications.where((n) => !n.isRead).length;
  }

  void addNotification(RemoteMessage message) {
    final notification = AppNotification(
      id: message.messageId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: message.notification?.title ?? 'New Notification',
      body: message.notification?.body ?? '',
      timestamp: DateTime.now(),
      payload: message.data,
    );
    
    _notifications.insert(0, notification);
    _updateUnreadCount();
    _saveNotifications();
  }

  void markAsRead(String id) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index != -1) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      _updateUnreadCount();
      _saveNotifications();
    }
  }

  void markAllAsRead() {
    _notifications.value = _notifications.map((n) => n.copyWith(isRead: true)).toList();
    _updateUnreadCount();
    _saveNotifications();
  }
}