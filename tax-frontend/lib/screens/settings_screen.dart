import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_client.dart';
import '../services/user_prefs.dart';
import '../services/youtube_key_provider.dart';
import 'package:go_router/go_router.dart';
import '../utils/theme.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  late final TextEditingController _urlController;
  late final TextEditingController _ytController;
  late final TextEditingController _emailController;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: ref.read(apiBaseUrlProvider));
    _ytController  = TextEditingController(text: ref.read(youtubeApiKeyProvider));
    _emailController = TextEditingController(text: ref.read(alertEmailProvider));
  }

  @override
  void dispose() {
    _urlController.dispose();
    _ytController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref.read(apiBaseUrlProvider.notifier).updateBaseUrl(_urlController.text);
    await ref.read(youtubeApiKeyProvider.notifier).update(_ytController.text);
    await ref.read(alertEmailProvider.notifier).update(_emailController.text);
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Settings saved.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/')),
        title: const Text('SETTINGS'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _label('SERVER (OPTIONAL)'),
            const SizedBox(height: 4),
            const Text(
              'Leave empty: the app runs on this phone. Prices come straight from Yahoo Finance and your '
              'portfolio, trades and alerts are saved on the device. Enter a WallStreet server address only '
              'if you run one, to share data across devices and get alert emails.',
              style: TextStyle(color: kGray2, fontSize: 11),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _urlController,
              decoration: const InputDecoration(hintText: 'Empty = on this phone'),
            ),
            const SizedBox(height: 24),

            _label('ALERT EMAIL'),
            const SizedBox(height: 4),
            const Text('Only used with a server. On the phone, alerts arrive as notifications.',
                style: TextStyle(color: kGray2, fontSize: 11)),
            const SizedBox(height: 8),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'you@example.com'),
            ),
            const SizedBox(height: 24),

            _label('YOUTUBE API KEY'),
            const SizedBox(height: 4),
            const Text(
              'Optional. Without a key, Learn shows picked videos. With one, it searches YouTube live. Get a free key at console.cloud.google.com (YouTube Data API v3).',
              style: TextStyle(color: kGray2, fontSize: 11),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _ytController,
              obscureText: true,
              decoration: const InputDecoration(
                  hintText: 'AIza...'),
            ),
            const SizedBox(height: 28),

            ElevatedButton(onPressed: _save, child: const Text('SAVE')),

            const SizedBox(height: 32),
            const Divider(color: kBorder),
            const SizedBox(height: 16),
            _label('ABOUT'),
            const SizedBox(height: 10),
            const Text(
              'WallStreet: NSE and BSE stocks in one place.\n'
              'Live prices · Technical signals · Capital gains tax · Portfolio P&L.\n'
              'Prices come from Yahoo Finance and can be delayed. Nothing here is investment or tax advice.',
              style: TextStyle(color: kGray2, fontSize: 12, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            color: kGray1),
      );
}
