import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'config.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const YaaraApp());
}

class YaaraApp extends StatelessWidget {
  const YaaraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Yaara',
      debugShowCheckedModeBanner: false,
      home: SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 1), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const ChatScreen()),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(1.0, 0.5),
            end: Alignment(0.06, 0.39),
            colors: [Color(0xFFFFDDFC), Color(0xFFD9D3D9)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset('assets/images/Yaara.png', width: 138, height: 138),
              const SizedBox(height: 20),
              const Text(
                'Tera Hamesha Wala Dost',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  fontFamily: 'Inter',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<String> messages = [];
  final TextEditingController _controller = TextEditingController();
  bool isTyping = false;

  @override
  void initState() {
    super.initState();
    loadMessages();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> saveMessages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('chatMessages', messages);
  }

  Future<void> loadMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final storedMessages = prefs.getStringList('chatMessages');
    if (storedMessages != null && mounted) {
      setState(() {
        messages.addAll(storedMessages);
      });
    }
  }

  Future<String> getChatGPTResponse(String userInput) async {
    try {
      final response = await http.post(
        AppConfig.chatEndpoint,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'userInput': userInput}),
      );

      if (response.statusCode != 200) {
        return "Oops! Kuch galat ho gaya 😓";
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return "Oops! Kuch galat ho gaya 😓";
      }

      final reply = decoded['reply'];
      return reply is String && reply.isNotEmpty
          ? reply
          : "Oops! Kuch galat ho gaya 😓";
    } on http.ClientException {
      return "Oops! Kuch galat ho gaya 😓";
    } on FormatException {
      return "Oops! Kuch galat ho gaya 😓";
    }
  }

  Future<void> sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      messages.add("You: $text");
      isTyping = true;
    });
    await saveMessages();

    _controller.clear();
    final aiReply = await getChatGPTResponse(text);

    if (!mounted) return;
    setState(() {
      messages.add("Yaara: $aiReply");
      isTyping = false;
    });
    await saveMessages();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFDDFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFC9C9C9),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/images/Yaara.png', height: 30),
            const SizedBox(width: 10),
            const Text('Yaara', style: TextStyle(color: Colors.black)),
          ],
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: messages.length + (isTyping ? 1 : 0),
                itemBuilder: (context, index) {
                  if (isTyping && index == messages.length) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text("Yaara is typing"),
                            SizedBox(width: 5),
                            SpinKitThreeBounce(color: Colors.black, size: 18),
                          ],
                        ),
                      ),
                    );
                  }

                  final isUser = messages[index].startsWith("You:");
                  return Align(
                    alignment:
                        isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 15,
                      ),
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(
                        color:
                            isUser ? const Color(0xFFCC41FF) : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        messages[index]
                            .replaceFirst("You: ", "")
                            .replaceFirst("Yaara: ", ""),
                        style: TextStyle(
                          color: isUser ? Colors.white : Colors.black,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFD9D3D9),
                borderRadius: BorderRadius.circular(15),
              ),
              margin: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(
                        hintText: 'Type something...',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: sendMessage,
                    icon: const Icon(Icons.send),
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
