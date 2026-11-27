import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/nb_theme.dart';
import '../../../core/widgets/nb_components.dart';
import '../data/auth_gateway.dart';
import '../domain/app_session.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), () async {
      await appSession.ready;
      if (mounted) context.go(appSession.onboarded ? '/discover' : '/welcome');
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      body: Center(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final progress = reduceMotion
                ? 1.0
                : Curves.easeOutCubic.transform(_controller.value);
            return Opacity(
              opacity: progress,
              child: Transform.translate(
                offset: Offset(0, (1 - progress) * 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _NearBeeMark(size: 72, progress: progress),
                    const SizedBox(height: 16),
                    Text(
                      'nearbee',
                      style: context.nbText.title.copyWith(letterSpacing: -0.5),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: constraints.maxHeight - 36,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: math.min(constraints.maxHeight * 0.48, 390),
                    child: const Center(child: _OrbitArtwork()),
                  ),
                  const SizedBox(height: 24),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      strings.welcomeTitle,
                      style: context.nbText.display,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      strings.welcomeSubtitle,
                      style: context.nbText.bodyL.copyWith(
                        color: context.nbColors.textSecondary,
                      ),
                    ),
                  ),
                  if (appSession.authRestoreFailed) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Your saved session could not be restored. Check your connection and try again.',
                      style: context.nbText.caption.copyWith(
                        color: context.nbColors.error,
                      ),
                      textAlign: TextAlign.start,
                    ),
                  ],
                  const SizedBox(height: 28),
                  NbButton(
                    label: strings.createAccount,
                    onPressed: () => context.go('/register'),
                  ),
                  const SizedBox(height: 12),
                  NbButton(
                    label: strings.logIn,
                    variant: NbButtonVariant.secondary,
                    onPressed: () => context.go('/login'),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    strings.adultNotice,
                    textAlign: TextAlign.center,
                    style: context.nbText.caption.copyWith(
                      color: context.nbColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _AuthPage(
      title: strings.detailsTitle,
      children: [
        NbTextInput(
          label: strings.email,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        NbTextInput(
          label: strings.password,
          controller: _password,
          obscureText: !_showPassword,
          textInputAction: TextInputAction.done,
          errorText: _error,
          suffix: IconButton(
            tooltip: _showPassword ? 'Hide password' : 'Show password',
            onPressed: () => setState(() => _showPassword = !_showPassword),
            icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          strings.passwordHint,
          style: context.nbText.caption.copyWith(
            color: context.nbColors.textSecondary,
          ),
        ),
        if (_error == null)
          const SizedBox(height: 20)
        else
          const SizedBox(height: 20),
        NbButton(
          label: strings.continueLabel,
          onPressed: _busy
              ? null
              : () async {
                  final email = _email.text.trim();
                  if (!email.contains('@') || _password.text.length < 10) {
                    setState(
                      () => _error = 'Enter a valid email and a password with at least 10 characters.',
                    );
                    return;
                  }
                  setState(() {
                    _busy = true;
                    _error = null;
                  });
                  try {
                    await appSession.register(email, _password.text);
                    if (context.mounted) context.go('/verify');
                  } catch (error) {
                    if (context.mounted) {
                      setState(() => _error = _authErrorMessage(error));
                    }
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
        ),
      ],
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _AuthPage(
      title: strings.welcomeBack,
      children: [
        NbTextInput(
          label: strings.email,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          errorText: _error,
        ),
        const SizedBox(height: 16),
        NbTextInput(
          label: strings.password,
          controller: _password,
          obscureText: true,
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: () => showNbToast(context, strings.passwordResetMock),
            child: Text(strings.forgotPassword),
          ),
        ),
        NbButton(
          label: strings.logIn,
          onPressed: _busy
              ? null
              : () async {
                  setState(() {
                    _busy = true;
                    _error = null;
                  });
                  try {
                    await appSession.signIn(_email.text.trim(), _password.text);
                    if (context.mounted) {
                      context.go(
                        appSession.onboarded
                            ? '/discover'
                            : appSession.emailVerified
                            ? '/onboarding/details'
                            : '/verify',
                      );
                    }
                  } catch (error) {
                    if (context.mounted) {
                      setState(() => _error = _authErrorMessage(error));
                    }
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
        ),
        Center(
          child: TextButton(
            onPressed: () => context.go('/register'),
            child: Text(strings.newHereCreateAccount),
          ),
        ),
      ],
    );
  }
}

class VerifyEmailPage extends StatefulWidget {
  const VerifyEmailPage({super.key});

  @override
  State<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class UnderageBlockPage extends StatelessWidget {
  const UnderageBlockPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: NbEmptyState(
          title: strings.underageTitle,
          message: strings.underageBody,
          icon: Icons.lock_outline,
          action: NbButton(
            label: strings.backToWelcome,
            onPressed: () => context.go('/welcome'),
          ),
        ),
      ),
    );
  }
}

class _VerifyEmailPageState extends State<VerifyEmailPage> {
  final _code = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _AuthPage(
      title: strings.verifyTitle,
      children: [
        Text(
          strings.verifyBody,
          style: context.nbText.body.copyWith(
            color: context.nbColors.textSecondary,
          ),
        ),
        const SizedBox(height: 24),
        NbTextInput(
          label: strings.verificationCode,
          controller: _code,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          errorText: _error,
        ),
        const SizedBox(height: 20),
        NbButton(
          label: strings.continueLabel,
          onPressed: _busy
              ? null
              : () async {
                  if (_code.text.trim().length != 6) {
                    setState(() => _error = strings.invalidVerificationCode);
                    return;
                  }
                  setState(() {
                    _busy = true;
                    _error = null;
                  });
                  try {
                    await appSession.verifyEmail(_code.text.trim());
                    if (context.mounted) context.go('/onboarding/details');
                  } catch (error) {
                    if (context.mounted) {
                      setState(() => _error = _authErrorMessage(error));
                    }
                  } finally {
                    if (mounted) setState(() => _busy = false);
                  }
                },
        ),
        Center(
          child: TextButton(
            onPressed: _busy
                ? null
                : () async {
                    try {
                      await appSession.resendVerification(appSession.email);
                      if (context.mounted) {
                        showNbToast(context, strings.resendCode);
                      }
                    } catch (error) {
                      if (context.mounted) {
                        setState(() => _error = _authErrorMessage(error));
                      }
                    }
                  },
            child: Text(strings.resendCode),
          ),
        ),
      ],
    );
  }
}

class BasicDetailsPage extends StatefulWidget {
  const BasicDetailsPage({super.key});

  @override
  State<BasicDetailsPage> createState() => _BasicDetailsPageState();
}

class _BasicDetailsPageState extends State<BasicDetailsPage> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  DateTime? _dob;
  String? _gender;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _FormPage(
      title: strings.detailsTitle,
      step: 1,
      children: [
        NbTextInput(
          label: strings.fullName,
          controller: _name,
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        NbTextInput(
          label: strings.username,
          controller: _username,
          hint: 'e.g. maya.rahman',
          textInputAction: TextInputAction.next,
        ),
        const SizedBox(height: 16),
        Text(
          strings.dateOfBirth,
          style: context.nbText.caption.copyWith(
            color: context.nbColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () async {
            final now = DateTime.now();
            final initial = _dob ?? DateTime(now.year - 18, now.month, now.day);
            final date = await showDatePicker(
              context: context,
              initialDate: initial,
              firstDate: DateTime(1900),
              lastDate: now,
            );
            if (!mounted) return;
            if (date != null) setState(() => _dob = date);
          },
          child: SizedBox(
            width: double.infinity,
            child: Text(
              _dob == null
                  ? 'Choose date'
                  : '${_dob!.year}-${_dob!.month.toString().padLeft(2, '0')}-${_dob!.day.toString().padLeft(2, '0')}',
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Gender (optional)',
          style: context.nbText.caption.copyWith(
            color: context.nbColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in [
              'Woman',
              'Man',
              'Non-binary',
              'Prefer not to say',
            ])
              NbChip(
                label: option,
                selected: _gender == option,
                onTap: () => setState(() => _gender = option),
              ),
          ],
        ),
        const SizedBox(height: 24),
        NbButton(
          label: strings.continueLabel,
          onPressed: () async {
            final username = _username.text.trim();
            if (_name.text.trim().length < 2 ||
                !RegExp(r'^[a-z0-9._]{3,30}$').hasMatch(username) ||
                _dob == null) {
              showNbToast(
                context,
                'Add your name, a valid username and date of birth.',
              );
              return;
            }
            if (!_isAdult(_dob!)) {
              await appSession.rejectUnderageAttempt();
              if (!context.mounted) return;
              context.go('/underage');
              return;
            }
            appSession.saveBasicDetails(
              name: _name.text.trim(),
              handle: username,
              dob: _dob!,
            );
            context.go('/onboarding/interests');
          },
        ),
      ],
    );
  }

  bool _isAdult(DateTime dob) {
    final now = DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age >= 18;
  }
}

class InterestsPage extends StatefulWidget {
  const InterestsPage({super.key});

  @override
  State<InterestsPage> createState() => _InterestsPageState();
}

class _InterestsPageState extends State<InterestsPage> {
  final _selected = <String>{};
  static const _interests = [
    'Music',
    'Sport & outdoors',
    'Food & drink',
    'Technology',
    'Art & design',
    'Travel',
    'Games',
    'Books & learning',
    'Fitness & wellbeing',
    'Business',
    'Culture & faith',
    'Nature & pets',
    'Social causes',
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _FormPage(
      title: strings.interestsTitle,
      step: 2,
      children: [
        Text(
          strings.interestsBody,
          style: context.nbText.body.copyWith(
            color: context.nbColors.textSecondary,
          ),
        ),
        const SizedBox(height: 20),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Chip(label: Text('${_selected.length}/10')),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final interest in _interests)
              NbChip(
                label: interest,
                selected: _selected.contains(interest),
                onTap: () {
                  setState(() {
                    if (_selected.contains(interest)) {
                      _selected.remove(interest);
                    } else if (_selected.length < 10) {
                      _selected.add(interest);
                    } else {
                      showNbToast(context, 'Choose up to 10 interests.');
                    }
                  });
                },
              ),
          ],
        ),
        const SizedBox(height: 28),
        NbButton(
          label: strings.continueLabel,
          enabled: _selected.length >= 3,
          onPressed: _selected.length >= 3
              ? () {
                  appSession.saveInterests(_selected);
                  context.go('/onboarding/occupation');
                }
              : null,
        ),
      ],
    );
  }
}

class OccupationPage extends StatefulWidget {
  const OccupationPage({super.key});

  @override
  State<OccupationPage> createState() => _OccupationPageState();
}

class _OccupationPageState extends State<OccupationPage> {
  final _custom = TextEditingController();
  String? _selected;
  static const _occupations = [
    'Student',
    'Designer',
    'Engineer',
    'Founder',
    'Creator',
    'Healthcare',
    'Teacher',
    'Freelancer',
    'Artist',
    'Marketing',
    'Finance',
    'Hospitality',
    'Other',
  ];

  @override
  void dispose() {
    _custom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _FormPage(
      title: strings.occupationTitle,
      step: 3,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final value in _occupations)
              NbChip(
                label: value,
                selected: value == _selected,
                onTap: () => setState(() => _selected = value),
              ),
          ],
        ),
        const SizedBox(height: 20),
        NbTextInput(
          label: strings.occupationCustom,
          controller: _custom,
          maxLines: 1,
        ),
        const SizedBox(height: 24),
        NbButton(
          label: strings.continueLabel,
          onPressed: () {
            appSession.saveOccupation(
              _custom.text.trim().isNotEmpty
                  ? _custom.text.trim()
                  : (_selected ?? ''),
            );
            context.go('/onboarding/profile');
          },
        ),
        Center(
          child: TextButton(
            onPressed: () {
              appSession.saveOccupation('');
              context.go('/onboarding/profile');
            },
            child: Text(strings.skipForNow),
          ),
        ),
      ],
    );
  }
}

class ProfileSetupPage extends StatefulWidget {
  const ProfileSetupPage({super.key});

  @override
  State<ProfileSetupPage> createState() => _ProfileSetupPageState();
}

class _ProfileSetupPageState extends State<ProfileSetupPage> {
  final _bio = TextEditingController();
  bool _photoSelected = false;

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return _FormPage(
      title: strings.profileSetupTitle,
      step: 4,
      children: [
        Center(
          child: Semantics(
            button: true,
            label: _photoSelected
                ? strings.samplePhotoSelected
                : strings.addProfilePhoto,
            child: InkWell(
              onTap: () => setState(() => _photoSelected = true),
              borderRadius: BorderRadius.circular(context.nbRadii.pill),
              child: Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.nbColors.surface2,
                  border: Border.all(
                    color: context.nbColors.borderStrong,
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  _photoSelected ? Icons.check : Icons.add_a_photo_outlined,
                  size: 32,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            _photoSelected
                ? strings.samplePhotoAdded
                : strings.profilePhotoRequired,
          ),
        ),
        const SizedBox(height: 24),
        NbTextInput(
          label: strings.bioOptional,
          controller: _bio,
          maxLines: 3,
          hint: strings.bioHint,
        ),
        const SizedBox(height: 20),
        Text(strings.socialsOptional, style: context.nbText.title),
        for (final platform in [
          strings.instagram,
          strings.tiktok,
          strings.facebook,
          strings.xSocial,
        ])
          Padding(
            padding: const EdgeInsetsDirectional.only(top: 12),
            child: NbTextInput(label: platform, hint: strings.socialUsername),
          ),
        const SizedBox(height: 24),
        NbButton(
          label: strings.finish,
          enabled: _photoSelected,
          onPressed: _photoSelected
              ? () {
                  appSession.setProfileBio(_bio.text);
                  appSession.saveProfilePhoto();
                  context.go('/onboarding/permissions');
                }
              : null,
        ),
      ],
    );
  }
}

class PermissionPrimingPage extends StatefulWidget {
  const PermissionPrimingPage({super.key});

  @override
  State<PermissionPrimingPage> createState() => _PermissionPrimingPageState();
}

class _PermissionPrimingPageState extends State<PermissionPrimingPage> {
  bool _onLocationPage = true;
  bool _locationGranted = false;
  bool _busy = false;
  String? _error;

  Future<void> _finish(BuildContext context) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await appSession.finishOnboarding(locationGranted: _locationGranted);
      if (context.mounted) context.go('/discover');
    } catch (error) {
      if (context.mounted) setState(() => _error = _authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final title = _onLocationPage
        ? strings.locationPrimingTitle
        : strings.permissionsTitle;
    final body = _onLocationPage
        ? strings.locationPrimingBody
        : strings.permissionsBody;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(24),
          child: Column(
            children: [
              const Spacer(),
              const _OrbitArtwork(),
              const SizedBox(height: 32),
              Text(
                title,
                style: context.nbText.h1,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                body,
                style: context.nbText.bodyL.copyWith(
                  color: context.nbColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              if (_onLocationPage) ...[
                const SizedBox(height: 20),
                Text(
                  strings.othersSeeNearby,
                  textAlign: TextAlign.center,
                  style: context.nbText.bodyStrong.copyWith(
                    color: context.nbColors.textPrimary,
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: context.nbText.caption.copyWith(
                    color: context.nbColors.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              const Spacer(),
              NbButton(
                label: _onLocationPage ? strings.allow : strings.finish,
                onPressed: _busy
                    ? null
                    : () async {
                        if (_onLocationPage) {
                          setState(() {
                            _busy = true;
                            _error = null;
                          });
                          try {
                            _locationGranted = await appSession
                                .requestLocationPermission();
                            if (_locationGranted && mounted) {
                              setState(() => _onLocationPage = false);
                            } else if (mounted) {
                              setState(() {
                                _error = strings.locationOffBody;
                              });
                            }
                          } catch (error) {
                            if (mounted) {
                              setState(() => _error = _authErrorMessage(error));
                            }
                          } finally {
                            if (mounted) setState(() => _busy = false);
                          }
                        } else {
                          await _finish(context);
                        }
                      },
              ),
              TextButton(
                onPressed: _busy
                    ? null
                    : () async {
                        if (_onLocationPage) {
                          setState(() => _onLocationPage = false);
                        } else {
                          await _finish(context);
                        }
                      },
                child: Text(strings.notNow),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthPage extends StatelessWidget {
  const _AuthPage({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: BackButton(onPressed: () => context.go('/welcome')),
    ),
    body: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 20, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: context.nbText.h1),
            const SizedBox(height: 24),
            ...children,
          ],
        ),
      ),
    ),
  );
}

class _FormPage extends StatelessWidget {
  const _FormPage({
    required this.title,
    required this.step,
    required this.children,
  });
  final String title;
  final int step;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: BackButton(onPressed: () => context.pop()),
      title: Text(
        AppLocalizations.of(context)!.onboardingStep(step, 5),
        style: context.nbText.caption,
      ),
    ),
    body: SafeArea(
      top: false,
      child: Column(
        children: [
          LinearProgressIndicator(
            value: step / 5,
            minHeight: 4,
            color: context.nbColors.accent,
            backgroundColor: context.nbColors.surface2,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.nbText.h1),
                  const SizedBox(height: 24),
                  ...children,
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

String _authErrorMessage(Object error) {
  if (error is AuthGatewayException) {
    return switch (error.message) {
      'email_exists' => 'An account with this email already exists.',
      'invalid_credentials' => 'The email or password is incorrect.',
      'email_delivery_unavailable' =>
        'We could not send a verification email. Try again shortly.',
      'invalid_or_expired_code' =>
        'That code has expired or is incorrect. Try again.',
      'invalid_refresh_token' ||
      'invalid_access_token' => 'Your session expired. Please sign in again.',
      _ when error.message.startsWith('Authentication is not configured') =>
        error.message,
      _ => 'We could not complete that request. Check your connection and try again.',
    };
  }
  return 'We could not complete that request. Check your connection and try again.';
}

class _NearBeeMark extends StatelessWidget {
  const _NearBeeMark({required this.size, required this.progress});
  final double size;
  final double progress;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    key: const ValueKey('nearbee-flight-path'),
    dimension: size,
    child: ExcludeSemantics(
      child: CustomPaint(
        painter: _MarkPainter(
          context.nbColors.textPrimary,
          context.nbColors.accent,
          progress,
        ),
      ),
    ),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.ink, this.signal, this.progress);
  final Color ink;
  final Color signal;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.34;
    final strokeWidth = size.width * 0.062;
    const startAngle = -math.pi / 4;
    const sweepAngle = -4.65;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final trail = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    for (final (start, end, opacity) in [
      (0.0, 0.34, 1.0),
      (0.34, 0.68, 0.52),
      (0.68, 1.0, 0.24),
    ]) {
      final visibleEnd = math.min(end, progress);
      if (visibleEnd <= start) continue;
      trail.color = ink.withValues(alpha: opacity);
      canvas.drawArc(
        bounds,
        startAngle + sweepAngle * start,
        sweepAngle * (visibleEnd - start),
        false,
        trail,
      );
    }

    final dot = Offset(
      center.dx + radius * math.cos(startAngle),
      center.dy + radius * math.sin(startAngle),
    );
    canvas.drawCircle(
      dot,
      size.width * 0.095,
      Paint()
        ..color = signal.withValues(alpha: progress)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size.width * 0.11),
    );
    canvas.drawCircle(
      dot,
      size.width * 0.095,
      Paint()..color = signal.withValues(alpha: progress),
    );
  }

  @override
  bool shouldRepaint(covariant _MarkPainter oldDelegate) =>
      oldDelegate.ink != ink ||
      oldDelegate.signal != signal ||
      oldDelegate.progress != progress;
}

class _OrbitArtwork extends StatelessWidget {
  const _OrbitArtwork();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 280,
      height: 280,
      child: CustomPaint(painter: _OrbitArtworkPainter(context.nbColors)),
    ),
  );
}

class _OrbitArtworkPainter extends CustomPainter {
  const _OrbitArtworkPainter(this.colors);
  final NbColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = Paint()
      ..color = colors.textPrimary.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final radius in [54.0, 88.0, 122.0]) {
      canvas.drawCircle(center, radius, stroke);
    }
    final points = [
      Offset(center.dx + 54, center.dy - 3),
      Offset(center.dx - 85, center.dy - 18),
      Offset(center.dx + 12, center.dy + 87),
      Offset(center.dx - 48, center.dy - 103),
      Offset(center.dx + 102, center.dy + 28),
      Offset(center.dx - 124, center.dy + 15),
    ];
    for (var index = 0; index < points.length; index++) {
      canvas.drawCircle(
        points[index],
        index == 2 ? 7 : 5,
        Paint()..color = index == 2 ? colors.accent : colors.textPrimary,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitArtworkPainter oldDelegate) =>
      oldDelegate.colors != colors;
}
