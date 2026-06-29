import 'package:flutter/material.dart';
import 'package:homehub/utils/utils.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';

// Toggle mock responses when backend is down
const bool kUseMockResponses = false;

// Optional: set a proxy URL if you use one
const String kProxyUrl = '';

// Retrying function that posts to the Rasa REST webhook with timeouts.
final Uri _rasaUri = Uri.parse(
  'https://hubi-chatbot.onrender.com/webhooks/rest/webhook',
);
const Map<String, String> _rasaHeaders = {'Content-Type': 'application/json'};

Future<List<dynamic>> postToRasaWithRetries(
  String senderId,
  String message,
) async {
  final body = jsonEncode({'sender': senderId, 'message': message});
  int attempts = 0;
  const int maxAttempts = 2;
  final timeouts = [Duration(seconds: 20), Duration(seconds: 30)];

  while (attempts < maxAttempts) {
    try {
      final resp = await http
          .post(_rasaUri, headers: _rasaHeaders, body: body)
          .timeout(timeouts[attempts]);
      if (resp.statusCode == 200) {
        final decoded = jsonDecode(resp.body);
        return decoded as List<dynamic>;
      } else {
        throw Exception('HTTP ${resp.statusCode}: ${resp.body}');
      }
    } on TimeoutException catch (_) {
      attempts++;
      if (attempts >= maxAttempts) rethrow;
      await Future.delayed(Duration(seconds: 1 * attempts));
    } catch (e) {
      attempts++;
      if (attempts >= maxAttempts) rethrow;
      await Future.delayed(Duration(seconds: 1 * attempts));
    }
  }
  throw Exception('Unreachable');
}

class HubiChatApp extends StatelessWidget {
  const HubiChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Hubi AI Assistant',
      home: const ChatScreen(),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Map<String, String>> _messages = [];

  final String rasaUrl =
      "https://hubi-chatbot.onrender.com/webhooks/rest/webhook";

  bool isBotTyping = false;

  Future<void> sendMessage(String message) async {
    if (message.trim().isEmpty) return;

    setState(() {
      _messages.add({"sender": "user", "text": message});
      isBotTyping = true; // show typing indicator
    });

    _controller.clear();

    // Mock mode for local testing
    if (kUseMockResponses) {
      Future.delayed(const Duration(milliseconds: 300), () {
        setState(() {
          _messages.add({
            "sender": "bot",
            "text": "(mock) Backend unavailable",
          });
          isBotTyping = false;
        });
      });
      return;
    }

    try {
      // Use retrying helper that applies timeouts and retries
      final List<dynamic> data = await postToRasaWithRetries('user1', message);
      for (var msg in data) {
        setState(() {
          _messages.add({"sender": "bot", "text": msg['text'] ?? "(no text)"});
        });
      }
    } catch (e) {
      // If a proxy is configured, try it as a fallback
      if (kProxyUrl.isNotEmpty) {
        try {
          final proxyResp = await http.post(
            Uri.parse(kProxyUrl),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({"sender": "user1", "message": message}),
          );
          if (proxyResp.statusCode == 200) {
            try {
              List<dynamic> data = jsonDecode(proxyResp.body);
              for (var msg in data) {
                setState(() {
                  _messages.add({
                    "sender": "bot",
                    "text": msg['text'] ?? "(no text)",
                  });
                });
              }
            } catch (e2) {
              setState(() {
                _messages.add({
                  "sender": "bot",
                  "text":
                      "Proxy returned invalid JSON: ${e2.toString()}\nBody: ${proxyResp.body}",
                });
              });
            }
          } else {
            setState(() {
              _messages.add({
                "sender": "bot",
                "text":
                    "Proxy error ${proxyResp.statusCode}: ${proxyResp.body}",
              });
            });
          }
        } catch (e2) {
          setState(() {
            _messages.add({
              "sender": "bot",
              "text":
                  "Network error: ${e.toString()} (proxy failed: ${e2.toString()})",
            });
          });
        }
      } else {
        setState(() {
          _messages.add({
            "sender": "bot",
            "text": "Network error: ${e.toString()}",
          });
        });
      }
    }

    setState(() {
      isBotTyping = false; // hide typing indicator
    });
  }

  Widget _buildMessage(Map<String, String> message) {
    bool isUser = message['sender'] == 'user';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
        decoration: BoxDecoration(
          color: isUser ? Colors.blue : Colors.grey[300],
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          message['text']!,
          style: TextStyle(color: isUser ? Colors.white : Colors.black),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "AI Assistant",
          style: TextStyle(color: Colors.black),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),

      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(10),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                return _buildMessage(_messages[index]);
              },
            ),
          ),

          // ---------------------------------
          //             BOT TYPING
          // ---------------------------------
          if (isBotTyping)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const SizedBox(width: 15),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Text(
                      "Hubi is thinking...",
                      style: TextStyle(
                        fontStyle: FontStyle.italic,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // ---------------------------------
          //            MESSAGE INPUT
          // ---------------------------------
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            color: Colors.blue[900],
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.camera_alt, color: Colors.white),
                  onPressed: () {},
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: "Message...",
                      hintStyle: TextStyle(color: Colors.white70),
                      border: InputBorder.none,
                    ),
                    onSubmitted: sendMessage,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.white),
                  onPressed: () => sendMessage(_controller.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
