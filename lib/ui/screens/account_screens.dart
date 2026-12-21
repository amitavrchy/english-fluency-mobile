import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/config.dart';
import '../../data/api.dart';
import '../../data/auth.dart';
import '../../data/billing.dart';
import '../widgets/common.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, required this.signup, this.next});
  final bool signup;
  final String? next;
  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(), email = TextEditingController(), password = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.signup ? 'Create account' : 'Sign in')),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (widget.signup)
            TextFormField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => (v ?? '').trim().isEmpty ? 'Enter your name' : null,
            ),
          TextFormField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email'),
            validator: (v) => !(v ?? '').contains('@') ? 'Enter a valid email' : null,
          ),
          TextFormField(
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password'),
            validator: (v) => (v ?? '').isEmpty ? 'Enter your password' : null,
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    if (!form.currentState!.validate()) return;
                    setState(() {
                      busy = true;
                      error = null;
                    });
                    try {
                      await ref
                          .read(authProvider.notifier)
                          .authenticate(email.text.trim(), password.text, name: widget.signup ? name.text.trim() : null);
                      if (context.mounted) {
                        final next = widget.next;
                        context.go(next != null && next.startsWith('/') && !next.startsWith('//') ? next : '/more');
                      }
                    } catch (e) {
                      if (mounted) setState(() => error = '$e');
                    } finally {
                      if (mounted) setState(() => busy = false);
                    }
                  },
            child: busy ? const CircularProgressIndicator() : Text(widget.signup ? 'Create account' : 'Sign in'),
          ),
        ],
      ),
    ),
  );
}

class UpgradeScreen extends ConsumerStatefulWidget {
  const UpgradeScreen({super.key});
  @override
  ConsumerState<UpgradeScreen> createState() => _UpgradeScreenState();
}

class _UpgradeScreenState extends ConsumerState<UpgradeScreen> {
  final transaction = TextEditingController(), phone = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    transaction.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider).value;
    return Scaffold(
      appBar: AppBar(title: const Text('Upgrade to Pro')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Unlock all of Bolo', style: Theme.of(context).textTheme.headlineSmall),
          AsyncView(
            value: ref.watch(billingPlansProvider),
            onRetry: () => ref.invalidate(billingPlansProvider),
            builder: (plans) {
              final b = plans.bkash;
              final number = b['number']?.toString() ?? '';
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('৳${b['amountBdt'] ?? ''} / month', style: Theme.of(context).textTheme.titleLarge),
                      Text('bKash ${b['accountType'] ?? ''}: $number'),
                      if (b['instructionsEn'] != null) Text('${b['instructionsEn']}'),
                      if (b['instructionsBn'] != null) Text('${b['instructionsBn']}'),
                      OutlinedButton.icon(
                        onPressed: number.isEmpty
                            ? null
                            : () async {
                                await Clipboard.setData(ClipboardData(text: number));
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('bKash number copied')));
                                }
                              },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy bKash Number'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (auth?.token == null) ...[
            const SizedBox(height: 16),
            const Text('Sign in to submit your payment and activate Pro.'),
            FilledButton(onPressed: () => context.push('/login?next=%2Fupgrade'), child: const Text('Sign in')),
            OutlinedButton(onPressed: () => context.push('/signup?next=%2Fupgrade'), child: const Text('Create account')),
          ] else ...[
            const SizedBox(height: 16),
            Text(auth?.user?.isProActive == true ? 'Pro active · expires ${auth?.user?.membershipExpiresAt ?? ''}' : 'Free membership'),
            TextField(
              controller: transaction,
              decoration: const InputDecoration(labelText: 'bKash TrxID (required)'),
            ),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Sender phone (optional)'),
            ),
            if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (transaction.text.trim().isEmpty) {
                        setState(() => error = 'Enter your TrxID.');
                        return;
                      }
                      setState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        await ApiClient(AppConfig.apiUrl, token: auth!.token).request(
                          'billing/bkash-submit',
                          body: {
                            'transactionId': transaction.text.trim(),
                            if (phone.text.trim().isNotEmpty) 'senderPhone': phone.text.trim(),
                          },
                        );
                        transaction.clear();
                        phone.clear();
                        ref.invalidate(paymentsProvider);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment submitted for review')));
                        }
                      } catch (e) {
                        if (mounted) setState(() => error = '$e');
                      } finally {
                        if (mounted) setState(() => busy = false);
                      }
                    },
              child: Text(busy ? 'Submitting…' : 'Submit payment'),
            ),
            OutlinedButton(
              onPressed: () async {
                try {
                  await ref.read(authProvider.notifier).refresh();
                  ref.invalidate(paymentsProvider);
                } catch (e) {
                  if (mounted) setState(() => error = '$e');
                }
              },
              child: const Text('Refresh Status'),
            ),
            const SectionHeader('Payment history'),
            AsyncView(
              value: ref.watch(paymentsProvider),
              onRetry: () => ref.invalidate(paymentsProvider),
              builder: (data) => Column(
                children: [
                  for (final p in data.payments)
                    ListTile(
                      title: Text(p.transactionId),
                      subtitle: Text('${p.createdAt}${p.adminNote.isEmpty ? '' : '\n${p.adminNote}'}'),
                      trailing: Chip(label: Text(p.status)),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
