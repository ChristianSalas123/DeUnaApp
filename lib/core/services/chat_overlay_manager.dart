import 'package:flutter/material.dart';

class ChatSession {
  final int referenceId;
  final String category;
  final String otherUserId;
  final String otherUserName;
  final String? otherUserPhoto;
  final String reason;

  ChatSession({
    required this.referenceId,
    required this.category,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserPhoto,
    required this.reason,
  });
}

class ChatOverlayManager {
  static final ChatOverlayManager _instance = ChatOverlayManager._internal();
  factory ChatOverlayManager() => _instance;
  ChatOverlayManager._internal();

  final ValueNotifier<ChatSession?> activeSession = ValueNotifier(null);
  final ValueNotifier<bool> isMinimized = ValueNotifier(false);

  void openChat({
    required int referenceId,
    required String category,
    required String otherUserId,
    required String otherUserName,
    String? otherUserPhoto,
    required String reason,
  }) {
    activeSession.value = ChatSession(
      referenceId: referenceId,
      category: category,
      otherUserId: otherUserId,
      otherUserName: otherUserName,
      otherUserPhoto: otherUserPhoto,
      reason: reason,
    );
    isMinimized.value = false;
  }

  void minimizeChat() {
    isMinimized.value = true;
  }

  void maximizeChat() {
    isMinimized.value = false;
  }

  void closeChat() {
    activeSession.value = null;
    isMinimized.value = false;
  }
}
