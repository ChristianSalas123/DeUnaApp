import 'package:flutter/material.dart';
import '../../../../core/services/chat_overlay_manager.dart';
import '../../../../core/services/database_service.dart';
import '../../../../core/services/auth_service.dart';

class GlobalChatOverlay extends StatefulWidget {
  final Widget child;

  const GlobalChatOverlay({super.key, required this.child});

  @override
  State<GlobalChatOverlay> createState() => _GlobalChatOverlayState();
}

class _GlobalChatOverlayState extends State<GlobalChatOverlay> {
  final ChatOverlayManager _manager = ChatOverlayManager();
  final TextEditingController _messageController = TextEditingController();
  
  Offset _bubblePosition = const Offset(20, 100);

  @override
  void initState() {
    super.initState();
    _manager.activeSession.addListener(_onStateChange);
    _manager.isMinimized.addListener(_onStateChange);
  }

  @override
  void dispose() {
    _manager.activeSession.removeListener(_onStateChange);
    _manager.isMinimized.removeListener(_onStateChange);
    _messageController.dispose();
    super.dispose();
  }

  void _onStateChange() {
    if (mounted) setState(() {});
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final session = _manager.activeSession.value;
    final currentUser = AuthService().currentUser;
    
    if (session == null || currentUser == null) return;

    _messageController.clear();
    
    try {
      await DatabaseService().sendMessage(
        senderUid: currentUser.id,
        receiverUid: session.otherUserId,
        referenceId: session.referenceId,
        category: session.category,
        content: text,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }

  Widget _buildBubble(ChatSession session) {
    return Positioned(
      left: _bubblePosition.dx,
      top: _bubblePosition.dy,
      child: GestureDetector(
        onPanUpdate: (details) {
          setState(() {
            _bubblePosition += details.delta;
          });
        },
        onTap: () {
          _manager.maximizeChat();
        },
        child: Material(
          color: Colors.transparent,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Colors.teal,
                backgroundImage: session.otherUserPhoto != null 
                    ? NetworkImage(session.otherUserPhoto!) 
                    : null,
                child: session.otherUserPhoto == null 
                    ? const Icon(Icons.person, color: Colors.white, size: 30) 
                    : null,
              ),
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.message, color: Colors.white, size: 12),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatWindow(ChatSession session) {
    final currentUser = AuthService().currentUser;
    
    return Positioned.fill(
      child: Material(
        color: Colors.black.withOpacity(0.6),
        child: SafeArea(
          child: Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E1E),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 10,
                  spreadRadius: 2,
                )
              ]
            ),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Colors.teal,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.white24,
                        backgroundImage: session.otherUserPhoto != null 
                            ? NetworkImage(session.otherUserPhoto!) 
                            : null,
                        child: session.otherUserPhoto == null 
                            ? const Icon(Icons.person, color: Colors.white) 
                            : null,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(session.otherUserName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            Text(session.reason, style: const TextStyle(color: Colors.white70, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.minimize, color: Colors.white),
                        onPressed: () => _manager.minimizeChat(),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => _manager.closeChat(),
                      ),
                    ],
                  ),
                ),
                
                // Messages List
                Expanded(
                  child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: DatabaseService().getMessages(session.referenceId, session.category, otherUid: session.otherUserId),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      
                      final messages = snapshot.data ?? [];
                      
                      if (messages.isEmpty) {
                        return const Center(child: Text('No hay mensajes aún', style: TextStyle(color: Colors.grey)));
                      }
                      
                      // Marcar como leídos si hay mensajes del otro usuario sin leer
                      if (currentUser != null) {
                        final unread = messages.any((m) => m['receiver_uid'] == currentUser.id && m['is_read'] == false);
                        if (unread) {
                          DatabaseService().markMessagesAsRead(session.referenceId, session.category, currentUser.id);
                        }
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final msg = messages[index];
                          final isMe = msg['sender_uid'] == currentUser?.id;
                          
                          return Align(
                            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              decoration: BoxDecoration(
                                color: isMe ? Colors.teal : Colors.grey.shade800,
                                borderRadius: BorderRadius.circular(16).copyWith(
                                  bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(16),
                                  bottomLeft: !isMe ? const Radius.circular(0) : const Radius.circular(16),
                                ),
                              ),
                              child: Text(
                                msg['content'] ?? '',
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                          );
                        },
                      );
                    }
                  ),
                ),
                
                // Input Field
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                    border: Border(top: BorderSide(color: Colors.grey.shade800)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            hintText: 'Escribe un mensaje...',
                            hintStyle: const TextStyle(color: Colors.grey),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            filled: true,
                            fillColor: Colors.grey.shade900,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      CircleAvatar(
                        backgroundColor: Colors.teal,
                        child: IconButton(
                          icon: const Icon(Icons.send, color: Colors.white, size: 20),
                          onPressed: _sendMessage,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        
        if (_manager.activeSession.value != null)
          _manager.isMinimized.value 
              ? _buildBubble(_manager.activeSession.value!)
              : _buildChatWindow(_manager.activeSession.value!),
      ],
    );
  }
}
