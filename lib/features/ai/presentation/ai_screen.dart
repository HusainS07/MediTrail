import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:meditrial/core/theme/app_theme.dart';
import 'package:meditrial/features/ai/application/ai_service.dart';
import 'package:meditrial/features/profile/application/profile_controller.dart';

class AIScreen extends ConsumerStatefulWidget {
  const AIScreen({super.key});

  @override
  ConsumerState<AIScreen> createState() => _AIScreenState();
}

class _AIScreenState extends ConsumerState<AIScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<AiChatMessage> _messages = [
    AiChatMessage(
      isUser: false,
      text:
          'Your question and health-profile details (age, gender, blood group, height/weight, allergies, conditions, medications, and dietary preferences) are sent to Google Gemini for context. Your name, contact details, chat history, and vault files are not sent.',
      timestamp: DateTime.now(),
    ),
  ];
  bool _isSending = false;

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      return;
    }
    final profile = ref.read(currentProfileProvider).asData?.value;
    if (profile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Complete your health profile to get personalized guidance.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _messages.add(
        AiChatMessage(isUser: true, text: text, timestamp: DateTime.now()),
      );
      _isSending = true;
    });

    _controller.clear();

    try {
      final response = await AiService().askQuestion(
        question: text,
        profile: profile,
      );

      if (mounted) {
        setState(() {
          _messages.add(
            AiChatMessage(
              isUser: false,
              text: response,
              timestamp: DateTime.now(),
            ),
          );
          _isSending = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _messages.add(
            AiChatMessage(
              isUser: false,
              text:
                  'I could not answer that right now. Please try again in a moment.',
              timestamp: DateTime.now(),
            ),
          );
          _isSending = false;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('AI request failed: $error')));
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).asData?.value;

    return Scaffold(
      appBar: AppBar(title: const Text('MediTrail AI')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  profile == null
                      ? 'Set up your health profile for personalized answers. Your vault and prior chats are never shared.'
                      : 'Your question and relevant health-profile details go to Google Gemini. Name, contact details, chat history, and vault files are not shared.',
                  style: const TextStyle(color: AppTheme.textSecondary),
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.builder(
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    return _ChatBubble(
                      isUser: message.isUser,
                      text: message.text,
                    );
                  },
                ),
              ),
              if (_isSending)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: CircularProgressIndicator(),
                ),
              const SizedBox(height: 12),
              const Text(
                'MediTrail AI provides general information, not diagnosis or treatment. Do not use it for emergencies; contact local emergency services. Consult a qualified doctor for medical decisions.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLines: null,
                      decoration: const InputDecoration(
                        hintText: 'Ask a health question',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton.small(
                    onPressed: _isSending ? null : _sendMessage,
                    child: const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({required this.isUser, required this.text});

  final bool isUser;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 270),
        decoration: BoxDecoration(
          color: isUser ? AppTheme.primaryNavy : const Color(0xFFE2E8F0),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          text,
          style: TextStyle(color: isUser ? Colors.white : AppTheme.textPrimary),
        ),
      ),
    );
  }
}
