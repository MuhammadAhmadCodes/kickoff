import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/primary_button.dart';

/// Change name and phone. The email is the account id and stays fixed.
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final FocusNode _phoneFocus = FocusNode();
  bool _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    final user = AppScope.of(context).auth.user;
    _name.text = user?.name ?? '';
    _phone.text = user?.phone ?? '';
    _email.text = user?.email ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final auth = AppScope.of(context).auth;
    FocusScope.of(context).unfocus();
    if (auth.busy || !(_form.currentState?.validate() ?? false)) return;

    final ok = await auth.updateProfile(
      name: _name.text.trim(),
      phone: _phone.text.trim(),
    );
    if (!mounted) return;
    if (ok) {
      showAppSnack(context, 'Profile updated.');
      Navigator.of(context).pop();
    } else {
      showAppSnack(
        context,
        auth.error ?? 'Could not update your profile.',
        error: true,
      );
      auth.clearError();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AppScope.of(context).auth;
    final theme = Theme.of(context);
    return GradientBackground(
      showOrbs: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: auth,
            builder: (context, _) => Column(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                  child: Row(
                    children: <Widget>[
                      IconButton(
                        tooltip: 'Back',
                        icon: const Icon(Icons.arrow_back_rounded),
                        onPressed: auth.busy
                            ? null
                            : () => Navigator.of(context).maybePop(),
                      ),
                      Text('Edit profile', style: theme.textTheme.titleLarge),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                    children: <Widget>[
                      Form(
                        key: _form,
                        child: Column(
                          children: <Widget>[
                            AppTextField(
                              controller: _name,
                              label: 'Full name',
                              icon: Icons.person_outline_rounded,
                              textInputAction: TextInputAction.next,
                              textCapitalization: TextCapitalization.words,
                              enabled: !auth.busy,
                              validator: Validators.name,
                              onSubmitted: (_) => _phoneFocus.requestFocus(),
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _phone,
                              label: 'Phone number',
                              icon: Icons.phone_outlined,
                              focusNode: _phoneFocus,
                              keyboardType: TextInputType.phone,
                              textInputAction: TextInputAction.done,
                              enabled: !auth.busy,
                              validator: Validators.phone,
                              onSubmitted: (_) => unawaited(_save()),
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _email,
                              label: 'Email (cannot be changed)',
                              icon: Icons.mail_outline_rounded,
                              enabled: false,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
          child: SafeArea(
            top: false,
            child: ListenableBuilder(
              listenable: auth,
              builder: (context, _) => PrimaryButton(
                label: 'Save changes',
                loading: auth.busy,
                onPressed: () => unawaited(_save()),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
