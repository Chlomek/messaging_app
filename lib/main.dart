import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:math';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://pgmkzrudgyynkftsnmif.supabase.co',
    anonKey: 'sb_publishable_aHVH-iAbDRUsckAELj9qLg_8Z11GOgt',
  );
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: BroadcastChatPage(),
    );
  }
}

class BroadcastChatPage extends StatefulWidget {
  const BroadcastChatPage({super.key});

  @override
  State<BroadcastChatPage> createState() => _BroadcastChatPageState();
}

class _BroadcastChatPageState extends State<BroadcastChatPage> {
  final TextEditingController _messageController = TextEditingController();
  final _supabase = Supabase.instance.client;
  final Set<String> _seenMessageIds = <String>{};

  late final RealtimeChannel _channel;

  late final String _activeUserId;
  bool _isRealtimeConnected = false;

  // One shared broadcast feed for both users.
  final List<_ChatMessage> _messages = [];

  @override
  void initState() {
    super.initState();
    _activeUserId = _generateSessionUserId();
    _initializeRealtime();
  }

  String _generateSessionUserId() {
    final random = Random();
    final value = 1000 + random.nextInt(9000);
    return value.toString();
  }

  @override
  void dispose() {
    _supabase.removeChannel(_channel);
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _initializeRealtime() async {
    _channel = _supabase.channel('main_room');

    _channel.onBroadcast(
      event: 'chat_message',
      callback: (payload) {
        final messageId = payload['message_id'] as String?;
        final senderId = payload['sender_id'] as String?;
        final text = payload['text'] as String?;

        if (messageId == null || senderId == null || text == null) {
          return;
        }

        if (_seenMessageIds.contains(messageId)) {
          return;
        }

        _seenMessageIds.add(messageId);

        if (!mounted) return;
        setState(() {
          _messages.add(
            _ChatMessage(
              id: messageId,
              senderId: senderId,
              text: text,
            ),
          );
        });
      },
    );

    _channel.subscribe((status, [error]) {
      if (!mounted) return;
      setState(() {
        _isRealtimeConnected = status == RealtimeSubscribeStatus.subscribed;
      });
      if (error != null) {
        debugPrint('Realtime subscribe error: $error');
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final messageId = '${DateTime.now().microsecondsSinceEpoch}_$_activeUserId';
    final messagePayload = <String, String>{
      'message_id': messageId,
      'sender_id': _activeUserId,
      'text': text,
    };

    _seenMessageIds.add(messageId);

    setState(() {
      _messages.add(
        _ChatMessage(id: messageId, senderId: _activeUserId, text: text),
      );
      _messageController.clear();
    });

    await _channel.sendBroadcastMessage(
      event: 'chat_message',
      payload: messagePayload,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messaging App (Broadcast)'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: Colors.blueGrey.shade50,
              child: Row(
                children: [
                  const Text(
                    'User ID:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _activeUserId,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color:
                          _isRealtimeConnected ? Colors.green : Colors.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _isRealtimeConnected ? 'online' : 'connecting',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const Spacer(),
                  const Text('broadcast: main_room'),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];
                  final isMine = message.senderId == _activeUserId;

                  return Align(
                    alignment: isMine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isMine
                            ? Colors.lightBlue.shade100
                            : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            message.senderId,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(message.text),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      decoration: const InputDecoration(
                        hintText: 'Type a message',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) {
                        _sendMessage();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _sendMessage,
                    child: const Text('Send'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  _ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
  });

  final String id;
  final String senderId;
  final String text;
}
