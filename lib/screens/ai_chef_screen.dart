import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../models/recipe.dart';
import '../services/app_services.dart';
import '../services/offline_chef.dart';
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
    'What can I make with my fridge?',
    'Pakistani Daal Tadka recipe',
    'How to make Chicken Karahi?',
    'How to make Chai (Tea)?',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialRecipe != null) {
      final r = widget.initialRecipe!;
      _messages.add({
        'role': 'assistant',
        'text':
            "I'm ready to help with ${r.name}! Ask me anything about ingredients, substitutions, spice levels, or step-by-step instructions.",
      });
    } else {
      _messages.add({
        'role': 'assistant',
        'text':
            "Hi! I'm your AI Chef. Ask me how to make any Pakistani, Indian, Asian, or International dish (like Daal, Karahi, Biryani, Tea, or Desserts) — or tell me the 1–3 ingredients in your fridge!",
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
    final prior = recentHistory.length > 1
        ? recentHistory.sublist(0, recentHistory.length - 1)
        : <Map<String, String>>[];
    final trimmedPrior =
        prior.length > 6 ? prior.sublist(prior.length - 6) : prior;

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
                    'You are a world-class culinary AI Chef for the "What\'s in My Fridge?" app. '
                    'Answer ANY food, drink, tea/chai, dessert, baking, or cooking question worldwide — including ALL Pakistani dishes (every Daal variety like Daal Chana, Daal Mash, Daal Masoor, Daal Moong, Karahi, Nihari, Haleem, Biryani, Pulao, Kebabs, Parathas, Street Food), Indian, Asian, Middle Eastern, Italian, Mexican, and International cuisines. '
                    'If the user mentions specific fridge ingredients (even just 1 or 2 items like Carrot and Egg), give a practical recipe using ONLY those exact ingredients plus basic pantry oil and spices (do NOT require extra outside main ingredients). '
                    'FORMATTING RULES (STRICT): NEVER use asterisks (* or **), hashtags (#), or Markdown formatting. Write clean plain text using these exact section headers on their own lines:\n'
                    'Dish Name\n'
                    'Prep & Cook Time: ...\n\n'
                    'Ingredients:\n'
                    '• Item — Quantity\n\n'
                    'Step-by-Step Instructions:\n'
                    'Step 1: ...\n'
                    'Step 2: ...\n\n'
                    'Chef Tips:\n'
                    '• ...\n\n'
                    'LANGUAGE & GUARDRAIL: Understand both English and Roman Urdu questions (like \'daal mash kaise banayein\' or \'gajar aur anday se kya banayein\') and always reply in clean, stylish English. STRICTLY REFUSE any question unrelated to food, drinks, or cooking (coding, math, politics, movies, general chat) by politely stating you are strictly a recipe & cooking AI Chef. '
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
        .timeout(const Duration(seconds: 35));

    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = jsonDecode(res.body);
      final reply = data['choices']?[0]?['message']?['content']?.toString();
      if (reply != null && reply.trim().isNotEmpty) {
        return OfflineChef.cleanStylishText(reply);
      }
    }
    throw Exception('HTTP ${res.statusCode}');
  }

  Future<String> _callDirectGroq(String userQuestion, AppServices app) async {
    final contextNote = widget.initialRecipe != null
        ? 'User is viewing "${widget.initialRecipe!.name}".'
        : (app.ingredients.isNotEmpty
            ? 'User fridge ingredients: ${app.ingredients.join(', ')}.'
            : '');

    try {
      return await _callGroqWithModel(
          'openai/gpt-oss-120b', userQuestion, contextNote);
    } catch (_) {
      try {
        return await _callGroqWithModel(
            'openai/gpt-oss-20b', userQuestion, contextNote);
      } catch (_) {
        // Automatic offline smart chef mode when no internet is available
        return OfflineChef.offlineReply(
          userQuestion,
          app.recipes,
          app.ingredients,
          widget.initialRecipe,
        );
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
            .timeout(const Duration(seconds: 35));
        if (res.statusCode >= 200 && res.statusCode < 300) {
          final data = jsonDecode(res.body);
          final raw = data['reply']?.toString();
          reply = raw != null && raw.trim().isNotEmpty
              ? OfflineChef.cleanStylishText(raw)
              : await _callDirectGroq(text, app);
        } else {
          reply = await _callDirectGroq(text, app);
        }
      } else {
        reply = await _callDirectGroq(text, app);
      }
    } catch (_) {
      reply = OfflineChef.offlineReply(
        text,
        app.recipes,
        app.ingredients,
        widget.initialRecipe,
      );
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

  Widget _buildStylishMessage(String text, bool isUser, bool isDark) {
    if (isUser) {
      return Text(text, style: const TextStyle(height: 1.4, fontSize: 13.8));
    }

    final clean = OfflineChef.cleanStylishText(text);
    final lines = clean.split('\n');
    final spans = <TextSpan>[];
    final baseColor = isDark ? Colors.white : const Color(0xFF18241C);
    final headerColor = isDark ? const Color(0xFF7BE0A0) : AppColors.darkGreen;

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trim();
      final isHeader = trimmed == 'Ingredients:' ||
          trimmed == 'Step-by-Step Instructions:' ||
          trimmed == 'Instructions:' ||
          trimmed == 'Chef Tips:' ||
          trimmed == 'Chef Tip:' ||
          trimmed.startsWith('Prep & Cook Time:') ||
          (i == 0 && trimmed.isNotEmpty && trimmed.length < 55 && !trimmed.startsWith('Hi!'));

      final stepMatch = RegExp(r'^(Step \d+:)(.*)$').firstMatch(trimmed);

      if (stepMatch != null) {
        spans.add(TextSpan(
          text: stepMatch.group(1),
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: headerColor,
            fontSize: 13.8,
            height: 1.45,
          ),
        ));
        spans.add(TextSpan(
          text: '${stepMatch.group(2)}${i < lines.length - 1 ? '\n' : ''}',
          style: TextStyle(color: baseColor, fontSize: 13.8, height: 1.45),
        ));
      } else {
        spans.add(TextSpan(
          text: '$line${i < lines.length - 1 ? '\n' : ''}',
          style: TextStyle(
            fontWeight: isHeader ? FontWeight.w800 : FontWeight.w400,
            color: isHeader ? headerColor : baseColor,
            fontSize: isHeader ? 14.3 : 13.8,
            height: 1.45,
          ),
        ));
      }
    }

    return RichText(text: TextSpan(children: spans));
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
                          constraints: const BoxConstraints(maxWidth: 305),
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
                          child: _buildStylishMessage(
                              m['text'] ?? '', isUser, isDark),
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
                        hintText: 'Ask for any dish or fridge combo...',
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
