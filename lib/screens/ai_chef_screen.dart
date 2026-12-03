import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/recipe.dart';
import '../services/app_services.dart';
import '../services/secure_config.dart';

class AiChefScreen extends StatefulWidget {
  final Recipe? initialRecipe;

  const AiChefScreen({super.key, this.initialRecipe});

  @override
  State<AiChefScreen> createState() => _AiChefScreenState();
}

class _AiChefScreenState extends State<AiChefScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<Map<String, String>> _messages = [];
  bool _loading = false;

  static const _endpoint =
      String.fromEnvironment('AI_CHEF_ENDPOINT', defaultValue: '');

  static const _quickPrompts = [
    'How to make Tea?',
    'How to make Chicken Karahi?',
    'Chicken Biryani recipe',
    'Quick Egg Omelette',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialRecipe != null) {
      final r = widget.initialRecipe!;
      _messages.add({
        'role': 'assistant',
        'text':
            "I'm ready to help with ${r.name}! Ask me anything about ingredients, quantities, substitutions, or cooking steps.",
      });
    } else {
      _messages.add({
        'role': 'assistant',
        'text':
            "Hi! I'm your AI Chef. Ask me how to make ANY dish or drink in the world—like Tea, Chicken Biryani, Karahi, or Pasta—and I'll give you exact ingredients, quantities, and step-by-step instructions!",
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<String> _callGroqWithModel(
    String model,
    String userQuestion,
    String contextNote,
  ) async {
    final apiKey = SecureConfig.groqApiKey();
    final recentHistory = _messages
        .where((m) => m['role'] == 'user' || m['role'] == 'assistant')
        .toList();
    // Exclude the just-added user message at the end
    final prior = recentHistory.length > 1
        ? recentHistory.sublist(0, recentHistory.length - 1)
        : <Map<String, String>>[];
    final trimmedPrior = prior.length > 6 ? prior.sublist(prior.length - 6) : prior;

    final res = await http
        .post(
          Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': model,
            'temperature': 0.7,
            'max_tokens': 1024,
            'messages': [
              {
                'role': 'system',
                'content':
                    'You are a friendly, expert culinary AI Chef (like ChatGPT) for the "What\'s in My Fridge?" app. '
                    'You can answer ANY food, drink, tea/chai, dessert, baking, ingredient substitution, or cooking question from anywhere in the world (Pakistani, Indian, Asian, Italian, Mexican, International, etc.) with NO dataset limitation. '
                    'Whenever the user asks how to make a dish or drink, ALWAYS respond in clear English with: '
                    '1) Prep & Cook Time, 2) Exact Ingredients with quantities, 3) Numbered step-by-step instructions, and 4) helpful tips. '
                    'STRICT GUARDRAIL: If the user asks about something completely unrelated to food, cooking, drinks, or kitchen topics (such as coding, math, politics, or general trivia), politely decline and remind them you only assist with recipes and cooking. '
                    '$contextNote',
              },
              ...trimmedPrior.map((m) => {
                    'role': m['role'] ?? 'user',
                    'content': m['text'] ?? '',
                  }),
              {'role': 'user', 'content': userQuestion},
            ],
          }),
        )
        .timeout(const Duration(seconds: 40));

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(res.body);
      final reply = data['choices']?[0]?['message']?['content']?.toString();
      if (reply != null && reply.trim().isNotEmpty) {
        return reply.trim();
      }
    }
    throw Exception('HTTP ${res.statusCode}: ${res.body}');
  }

  Future<String> _callDirectGroq(String userQuestion, AppServices app) async {
    final contextNote = widget.initialRecipe != null
        ? 'The user is currently viewing "${widget.initialRecipe!.name}".'
        : (app.ingredients.isNotEmpty
            ? 'For reference, the user currently has these ingredients in their fridge: ${app.ingredients.join(', ')}.'
            : '');

    try {
      return await _callGroqWithModel(
          'openai/gpt-oss-120b', userQuestion, contextNote);
    } catch (_) {
      try {
        return await _callGroqWithModel(
            'openai/gpt-oss-20b', userQuestion, contextNote);
      } catch (e2) {
        return 'Unable to reach live Groq AI Chef right now ($e2). Please check your internet connection and try again.';
      }
    }
  }

  Future<void> _send([String? override]) async {
    final text = (override ?? _input.text).trim();
    if (text.isEmpty || _loading) return;
    if (override == null) _input.clear();

    setState(() {
      _messages.add({'role': 'user', 'text': text});
      _loading = true;
    });
    _scrollToBottom();

    final app = context.read<AppServices>();
    String reply;

    try {
      if (_endpoint.isNotEmpty) {
        final res = await http
            .post(
              Uri.parse(_endpoint),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'message': text,
                'ingredients': app.ingredients,
                'history': _messages.take(_messages.length - 1).toList(),
              }),
            )
            .timeout(const Duration(seconds: 40));
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final data = jsonDecode(res.body);
          reply = data['reply']?.toString() ??
              await _callDirectGroq(text, app);
        } else {
          reply = await _callDirectGroq(text, app);
        }
      } else {
        reply = await _callDirectGroq(text, app);
      }
    } catch (e) {
      reply =
          'Could not connect to AI Chef ($e). Please check your internet connection.';
    }

    if (!mounted) return;
    setState(() {
      _messages.add({'role': 'assistant', 'text': reply});
      _loading = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Chef'),
        actions: [
          IconButton(
            tooltip: 'Clear chat',
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => setState(() => _messages.clear()),
          ),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 6),
          const CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.mintSoft,
            child: Icon(
              Icons.smart_toy_rounded,
              size: 30,
              color: AppColors.primaryGreen,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              itemCount: _messages.length + (_loading ? 1 : 0),
              itemBuilder: (context, i) {
                if (i == _messages.length) {
                  return const Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.primaryGreen,
                        ),
                      ),
                    ),
                  );
                }
                final m = _messages[i];
                final isUser = m['role'] == 'user';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: isUser
                        ? MainAxisAlignment.end
                        : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (!isUser) ...[
                        const CircleAvatar(
                          radius: 14,
                          backgroundColor: AppColors.mintSoft,
                          child: Icon(
                            Icons.smart_toy_rounded,
                            size: 16,
                            color: AppColors.primaryGreen,
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          constraints: const BoxConstraints(maxWidth: 295),
                          decoration: BoxDecoration(
                            color: isUser
                                ? (isDark
                                    ? const Color(0xFF1F5D3A)
                                    : const Color(0xFFD9F0E1))
                                : Theme.of(context).cardColor,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(18),
                              topRight: const Radius.circular(18),
                              bottomLeft: Radius.circular(isUser ? 18 : 4),
                              bottomRight: Radius.circular(isUser ? 4 : 18),
                            ),
                            border: isUser
                                ? null
                                : Border.all(
                                    color: isDark
                                        ? Colors.white12
                                        : AppColors.borderLight,
                                  ),
                          ),
                          child: Text(
                            m['text'] ?? '',
                            style: const TextStyle(height: 1.4, fontSize: 13.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Column(
              children: [
                const Text(
                  'Try asking...',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: _quickPrompts
                      .map(
                        (p) => ActionChip(
                          label: Text(p, style: const TextStyle(fontSize: 12)),
                          backgroundColor: isDark
                              ? AppColors.cardDark
                              : AppColors.mintSoft,
                          side: BorderSide.none,
                          onPressed: () => _send(p),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      onSubmitted: (_) => _send(),
                      minLines: 1,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Ask how to make any dish or drink...',
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide(
                            color: isDark
                                ? Colors.white12
                                : AppColors.borderLight,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primaryGreen,
                    child: IconButton(
                      onPressed: _loading ? null : () => _send(),
                      icon: const Icon(Icons.chevron_right_rounded,
                          color: Colors.white, size: 28),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
