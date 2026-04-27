import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  await Supabase.initialize(
    url: 'https://pgmkzrudgyynkftsnmif.supabase.co',
    anonKey: 'sb_publishable_aHVH-iAbDRUsckAELj9qLg_8Z11GOgt',
  );
  runApp(MainApp());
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

  // This can be replaced later by Supabase auth user IDs.
  final List<String> _users = ['user_001', 'user_002'];
  String _activeUserId = 'user_001';

  // One shared broadcast feed for both users.
  final List<_ChatMessage> _messages = [
    _ChatMessage(senderId: 'user_001', text: 'Hey there!'),
    _ChatMessage(senderId: 'user_002', text: 'Hi! This is the same broadcast.'),
  ];

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add(_ChatMessage(senderId: _activeUserId, text: text));
      _messageController.clear();
    });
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
                  DropdownButton<String>(
                    value: _activeUserId,
                    items: _users
                        .map((userId) => DropdownMenuItem<String>(
                              value: userId,
                              child: Text(userId),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _activeUserId = value;
                      });
                    },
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
                      onSubmitted: (_) => _sendMessage(),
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
  _ChatMessage({required this.senderId, required this.text});

  final String senderId;
  final String text;
}
