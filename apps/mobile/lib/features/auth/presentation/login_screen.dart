import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../domain/auth_gateway.dart';
import '../domain/customer.dart';
import '../state/session_provider.dart';

/// Login: Google account when Firebase is on, local demo form otherwise.
class LoginScreen extends ConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gateway = ref.watch(authGatewayProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Masthead(),
                  const SizedBox(height: Space.xl),
                  if (gateway == null)
                    const _DemoForm()
                  else
                    _GoogleSignIn(gateway: gateway),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Masthead extends StatelessWidget {
  const _Masthead();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            border: Border.all(color: Palette.ink, width: 2),
            borderRadius: BorderRadius.circular(6),
          ),
          child: const Text('DONBURI X', style: ticketStyle),
        ),
        const SizedBox(height: Space.lg),
        Text(
          'Racik bowl,\nambil tanpa antre.',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w900,
            height: 1.15,
          ),
        ),
        const SizedBox(height: Space.sm),
        const Text(
          'Pilih nasi, protein, saus, dan topping. Dapur mulai memasak saat '
          'pesanan Anda masuk antrean.',
          style: TextStyle(color: Palette.inkSoft, height: 1.4),
        ),
      ],
    );
  }
}

class _GoogleSignIn extends StatefulWidget {
  const _GoogleSignIn({required this.gateway});

  final AuthGateway gateway;

  @override
  State<_GoogleSignIn> createState() => _GoogleSignInState();
}

class _GoogleSignInState extends State<_GoogleSignIn> {
  bool _busy = false;
  String? _error;

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Session state follows the gateway's auth stream.
      await widget.gateway.signInWithGoogle();
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_error != null) ...[
          Notice(
            key: const Key('login-error'),
            message: _error!,
            tone: NoticeTone.error,
          ),
          const SizedBox(height: Space.md),
        ],
        FilledButton.icon(
          key: const Key('login-google'),
          onPressed: _busy ? null : _signIn,
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.account_circle_outlined),
          label: Text(_busy ? 'Menghubungkan…' : 'Masuk dengan Google'),
        ),
        const SizedBox(height: Space.md),
        const Text(
          'Kami hanya memakai nama dan email akun Google untuk pesanan Anda.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Palette.inkSoft),
        ),
      ],
    );
  }
}

class _DemoForm extends ConsumerStatefulWidget {
  const _DemoForm();

  @override
  ConsumerState<_DemoForm> createState() => _DemoFormState();
}

class _DemoFormState extends ConsumerState<_DemoForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    _formKey.currentState!.validate(); // Menampilkan pesan di form.
    // login memvalidasi ulang dan mencatat penolakan ke log keamanan.
    ref
        .read(sessionProvider.notifier)
        .login(name: _name.text, email: _email.text);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            key: const Key('login-name'),
            controller: _name,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Nama'),
            validator: Customer.validateName,
          ),
          const SizedBox(height: Space.md),
          TextFormField(
            key: const Key('login-email'),
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            decoration: const InputDecoration(labelText: 'Email'),
            validator: Customer.validateEmail,
          ),
          const SizedBox(height: Space.lg),
          FilledButton(
            key: const Key('login-submit'),
            onPressed: _submit,
            child: const Text('Masuk'),
          ),
          const SizedBox(height: Space.md),
          const Notice(
            message:
                'Mode demo: akun lokal tanpa kata sandi. Data tersimpan di '
                'perangkat ini.',
          ),
        ],
      ),
    );
  }
}
