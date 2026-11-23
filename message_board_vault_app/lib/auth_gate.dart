import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'models/app_user.dart';
import 'screens/board_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_service.dart';
import 'services/error_messages.dart';
import 'services/user_service.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final AuthService _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authService.authState,
      initialData: _authService.currentUser,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _AuthErrorScreen();
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const _GateLoadingScreen(label: 'Checking your account…');
        }
        final user = snapshot.data;
        if (user == null) return const LoginScreen();
        return ProfileGate(user: user);
      },
    );
  }
}

class ProfileGate extends StatefulWidget {
  const ProfileGate({required this.user, super.key});

  final User user;

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  final UserService _userService = UserService();
  late Stream<AppUser?> _profileStream;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _firstName = TextEditingController();
  final TextEditingController _lastName = TextEditingController();
  final TextEditingController _role = TextEditingController();
  bool _saving = false;
  String? _saveError;

  @override
  void initState() {
    super.initState();
    _profileStream = _userService.watchProfile(widget.user.uid);
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _role.dispose();
    super.dispose();
  }

  void _retry() {
    setState(() => _profileStream = _userService.watchProfile(widget.user.uid));
  }

  Future<void> _createMissingProfile() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      await _userService.createProfileIfMissing(
        uid: widget.user.uid,
        firstName: _firstName.text,
        lastName: _lastName.text,
        role: _role.text,
      );
      if (mounted) _retry();
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _saveError = 'Account created, profile not saved. '
              '${_friendlyProfileError(error)}';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _friendlyProfileError(Object error) {
    if (error.toString().contains('permission-denied')) {
      return 'You do not have permission to save this profile.';
    }
    if (error.toString().contains('unavailable') ||
        error.toString().contains('network')) {
      return 'Check your internet connection and try again.';
    }
    return 'Please try again.';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AppUser?>(
      stream: _profileStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _GateLoadingScreen(label: 'Loading your profile…');
        }
        if (snapshot.hasError) {
          return _ProfileProblemScreen(error: snapshot.error, onRetry: _retry);
        }
        final profile = snapshot.data;
        if (profile != null) return BoardScreen(profile: profile);
        return _MissingProfileScreen(
          formKey: _formKey,
          firstName: _firstName,
          lastName: _lastName,
          role: _role,
          saving: _saving,
          error: _saveError,
          onSave: _createMissingProfile,
        );
      },
    );
  }
}

class _MissingProfileScreen extends StatelessWidget {
  const _MissingProfileScreen({
    required this.formKey,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.saving,
    required this.error,
    required this.onSave,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController firstName;
  final TextEditingController lastName;
  final TextEditingController role;
  final bool saving;
  final String? error;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(Icons.person_outline, size: 42),
                      const SizedBox(height: 12),
                      Text(
                        'Finish setting up your profile',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Account created, profile not saved. Add your profile '
                        'details below to finish setup and enter the board.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: firstName,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'First name',
                        ),
                        validator: _requiredValidator,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: lastName,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Last name',
                        ),
                        validator: _requiredValidator,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: role,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Role'),
                        validator: _requiredValidator,
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: saving ? null : onSave,
                        child: saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text('Save profile'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String? _requiredValidator(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;
}

class _ProfileProblemScreen extends StatelessWidget {
  const _ProfileProblemScreen({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_outlined, size: 48),
              const SizedBox(height: 16),
              Text(
                firestoreErrorMessage(
                  error,
                  action: 'load your profile',
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthErrorScreen extends StatelessWidget {
  const _AuthErrorScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Text('Authentication is temporarily unavailable. Restart the app.'),
      ),
    );
  }
}

class _GateLoadingScreen extends StatelessWidget {
  const _GateLoadingScreen({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(label),
          ],
        ),
      ),
    );
  }
}
