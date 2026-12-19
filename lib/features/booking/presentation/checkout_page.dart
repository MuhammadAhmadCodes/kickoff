import '../../../core/config/demo_mode.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/primary_button.dart';
import '../../seats/domain/booking_draft.dart';
import '../data/payment_gateway.dart';
import '../domain/card_details.dart';
import 'checkout_controller.dart';
import 'widgets/card_formatters.dart';
import 'widgets/card_preview.dart';
import 'widgets/order_summary.dart';

/// Step 2 of booking: review the order and pay by card (simulated).
class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, required this.draft});

  final BookingDraft draft;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final GlobalKey<FormState> _form = GlobalKey<FormState>();
  final TextEditingController _number = TextEditingController();
  final TextEditingController _holder = TextEditingController();
  final TextEditingController _expiry = TextEditingController();
  final TextEditingController _cvv = TextEditingController();
  final FocusNode _holderFocus = FocusNode();
  final FocusNode _expiryFocus = FocusNode();
  final FocusNode _cvvFocus = FocusNode();

  CheckoutController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final deps = AppScope.of(context);
    _controller = CheckoutController(
      draft: widget.draft,
      userId: deps.auth.user?.id ?? '',
      inventory: deps.seats,
      payments: deps.payments,
      bookings: deps.bookings,
    );
    // Prefill the card holder with the account name.
    _holder.text = deps.auth.user?.name ?? '';
  }

  @override
  void dispose() {
    _controller?.dispose();
    _number.dispose();
    _holder.dispose();
    _expiry.dispose();
    _cvv.dispose();
    _holderFocus.dispose();
    _expiryFocus.dispose();
    _cvvFocus.dispose();
    super.dispose();
  }

  void _useTestCard() {
    _number.text = SimulatedPaymentGateway.demoSuccessCard;
    _expiry.text = '12/30';
    _cvv.text = '123';
    if (_holder.text.trim().isEmpty) _holder.text = 'Test Fan';
    _form.currentState?.validate();
    FocusScope.of(context).unfocus();
  }

  Future<void> _pay() async {
    final c = _controller!;
    FocusScope.of(context).unfocus();
    if (c.isProcessing) return;
    if (!(_form.currentState?.validate() ?? false)) return;

    unawaited(HapticFeedback.mediumImpact());
    final ok = await c.pay(
      CardDetails(
        number: _number.text,
        holder: _holder.text,
        expiry: _expiry.text,
        cvv: _cvv.text,
      ),
    );
    if (!mounted) return;

    if (ok) {
      unawaited(
        Navigator.of(context).pushNamedAndRemoveUntil(
          AppRoutes.success,
          (route) => route.settings.name == AppRoutes.home,
          arguments: c.booking,
        ),
      );
    } else if (c.seatsLost) {
      await _showSeatsLost(c.error ?? 'Some seats are no longer available.');
    }
  }

  Future<void> _showSeatsLost(String message) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.event_seat_rounded),
        title: const Text('Seats no longer available'),
        content: Text(message),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Choose seats again'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller!;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        return PopScope(
          // Leaving in the middle of a payment could orphan the booking.
          canPop: !c.isProcessing,
          child: GradientBackground(
            showOrbs: false,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                bottom: false,
                child: Column(
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                      child: Row(
                        children: <Widget>[
                          IconButton(
                            tooltip: 'Back',
                            icon: const Icon(Icons.arrow_back_rounded),
                            onPressed: c.isProcessing
                                ? null
                                : () => Navigator.of(context).maybePop(),
                          ),
                          Text('Checkout', style: theme.textTheme.titleLarge),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                        children: <Widget>[
                          FadeSlideIn(child: OrderSummary(controller: c)),
                          const SizedBox(height: 24),
                          Text('Payment', style: theme.textTheme.titleLarge),
                          const SizedBox(height: 14),
                          FadeSlideIn(
                            delay: const Duration(milliseconds: 120),
                            child: ListenableBuilder(
                              listenable: Listenable.merge(<Listenable>[
                                _number,
                                _holder,
                                _expiry,
                              ]),
                              builder: (context, _) => CardPreview(
                                number: _number.text,
                                holder: _holder.text,
                                expiry: _expiry.text,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          _buildForm(c),
                          const SizedBox(height: 14),
                          _ErrorBanner(message: c.seatsLost ? null : c.error),
                          const SizedBox(height: 6),
                          _DemoNote(
                            onUseTestCard: c.isProcessing ? null : _useTestCard,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: context.palette.outline),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: PrimaryButton(
                    label: 'Pay ${Fmt.money(c.total)}',
                    icon: Icons.lock_rounded,
                    loading: c.isProcessing,
                    onPressed: () => unawaited(_pay()),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildForm(CheckoutController c) {
    final enabled = !c.isProcessing;
    return Form(
      key: _form,
      child: Column(
        children: <Widget>[
          AppTextField(
            controller: _number,
            label: 'Card number',
            icon: Icons.credit_card_rounded,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            enabled: enabled,
            inputFormatters: const <TextInputFormatter>[CardNumberFormatter()],
            autofillHints: const <String>[AutofillHints.creditCardNumber],
            validator: (value) =>
                Validators.cardNumber(value, checkDigit: !DemoMode.anyCard),
            onSubmitted: (_) => _holderFocus.requestFocus(),
          ),
          const SizedBox(height: 14),
          AppTextField(
            controller: _holder,
            label: 'Name on card',
            icon: Icons.person_outline_rounded,
            focusNode: _holderFocus,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            enabled: enabled,
            autofillHints: const <String>[AutofillHints.creditCardName],
            validator: Validators.name,
            onSubmitted: (_) => _expiryFocus.requestFocus(),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: AppTextField(
                  controller: _expiry,
                  label: 'Expiry',
                  hint: 'MM/YY',
                  icon: Icons.event_rounded,
                  focusNode: _expiryFocus,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  enabled: enabled,
                  inputFormatters: const <TextInputFormatter>[
                    ExpiryFormatter(),
                  ],
                  validator: Validators.expiry(
                    DateTime.now,
                    allowPast: DemoMode.anyCard,
                  ),
                  onSubmitted: (_) => _cvvFocus.requestFocus(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: AppTextField(
                  controller: _cvv,
                  label: 'CVV',
                  icon: Icons.password_rounded,
                  focusNode: _cvvFocus,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  enabled: enabled,
                  obscure: true,
                  inputFormatters: <TextInputFormatter>[
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                  ],
                  validator: Validators.cvv,
                  onSubmitted: (_) => unawaited(_pay()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: palette.danger.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.error_outline_rounded,
                    color: palette.danger,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      message!,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: palette.danger),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _DemoNote extends StatelessWidget {
  const _DemoNote({required this.onUseTestCard});

  final VoidCallback? onUseTestCard;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.accentSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                Icons.science_outlined,
                size: 18,
                color: theme.colorScheme.onSurface,
              ),
              const SizedBox(width: 8),
              Text('Demo payment', style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            DemoMode.anyCard
                ? 'No real money is charged. Any 16-digit card number, expiry and '
                      'CVV works. Ending 0002 is declined, 9995 has insufficient '
                      'funds, and 0119 simulates a bank timeout.'
                : 'No real money is charged. Card ending 0002 is declined, 9995 '
                      'has insufficient funds, and 0119 simulates a bank timeout.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: onUseTestCard,
            style: TextButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 36),
            ),
            child: const Text('Fill in a test card'),
          ),
        ],
      ),
    );
  }
}
