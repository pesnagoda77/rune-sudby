import 'dart:async';
import 'package:activation_codes/activation_codes.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/billing_service.dart';
import '../services/rune_code_service.dart';
import '../l10n/app_localizations.dart';

class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  final BillingService _billing = BillingService();
  final RuneCodeService _codes = RuneCodeService();

  AppLocalizations get l10n => AppLocalizations.of(context)!;
  StreamSubscription<String>? _messagesSub;
  bool _loading = true;
  bool _buying = false;
  bool _restoring = false;
  bool _active = false; // премиум уже активен

  static const _bg = Color(0xFF0D0D1A);
  static const _accent = Color(0xFFFFD700);
  static const _card = Color(0xFF1A1A2E);
  static const _text = Colors.white;
  static const _textMid = Color(0xFF8888AA);

  static const _subscriptionCenterUrl =
      'https://play.google.com/store/account/subscriptions?package=com.slavanapps.runeday';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _messagesSub = _billing.messages.listen(_onMessage);
    await _billing.init();
    await _codes.init();
    final active = await _billing.isPremium();
    if (mounted) {
      setState(() {
        _active = active;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _messagesSub?.cancel();
    super.dispose();
  }

  void _onMessage(String messageKey) {
    if (!mounted) return;
    final text = AppLocalizations.of(context).t(messageKey);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _buy(ProductDetails? product) async {
    if (product == null || _buying) return;
    setState(() => _buying = true);
    try {
      await _billing.buyProduct(product);
      final ok = await _billing.waitForPremium();
      if (!mounted) return;
      Navigator.pop(context, ok);
    } catch (_) {
      _onMessage('msgPurchaseError');
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  Future<void> _restore() async {
    if (_restoring) return;
    setState(() => _restoring = true);
    final premium = await _billing.restore();
    if (!mounted) return;
    setState(() => _restoring = false);
    _onMessage(premium ? 'msgRestored' : 'msgNothingToRestore');
  }

  Future<void> _manageSubscription() async {
    try {
      final ok = await launchUrl(
        Uri.parse(_subscriptionCenterUrl),
        mode: LaunchMode.externalApplication,
      );
      if (!ok && mounted) {
        _onMessage('couldNotOpenPlay');
      }
    } catch (_) {
      _onMessage('manageManualHint');
    }
  }

  // ── Task 091: активация кодов ─────────────────────────────────

  Map<CodeError, String> _codeMessages(AppLocalizations l10n) => {
        CodeError.malformed: l10n.t('codeMalformed'),
        CodeError.wrongApp: l10n.t('codeWrongApp'),
        CodeError.unknownType: l10n.t('codeUnknownType'),
        CodeError.expired: l10n.t('codeExpired'),
        CodeError.badSignature: l10n.t('codeBadSignature'),
        CodeError.limitReached: l10n.t('codeLimitReached'),
        CodeError.disabled: l10n.t('codeDisabled'),
        CodeError.network: l10n.t('codeNetwork'),
        CodeError.server: l10n.t('codeServerError'),
        CodeError.alreadyUsed: l10n.t('codeAlreadyUsed'),
      };

  Future<CodeResult> _redeemCode(String code) async {
    final result = await _codes.redeem(code);
    if (result.ok && !result.alreadyUsed) {
      await _billing.applyCodeResult(result);
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('codeActivated'))),
        );
      }
    }
    return result;
  }

  Future<void> _showCodeDialog() async {
    final l10n = AppLocalizations.of(context);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          l10n.t('codeDialogTitle'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: _text, fontSize: 18),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ActivationCodeField(
            onRedeem: _redeemCode,
            buttonText: l10n.t('codeActivate'),
            accentColor: _accent,
            messages: _codeMessages(l10n),
            inputDecoration: InputDecoration(
              hintText: l10n.t('codeHint'),
              isDense: true,
              filled: true,
              fillColor: _bg,
              hintStyle: const TextStyle(color: _textMid, fontSize: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: _accent.withOpacity(0.3)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: _accent.withOpacity(0.3)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _accent),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.t('later'),
                style: const TextStyle(color: _accent)),
          ),
        ],
      ),
    );
  }

  // ──────────────────────────────────────────────────────────────

  String _priceText(ProductDetails? product) {
    if (product == null) return '—';
    final price = _billing.displayPrice(product);
    return price.isEmpty ? '—' : price;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _text),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _accent))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_active) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        margin: const EdgeInsets.only(top: 6),
                        decoration: BoxDecoration(
                          color: _accent.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: _accent.withOpacity(0.5)),
                        ),
                        child: Row(children: [
                          Icon(Icons.verified, color: _accent, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.t('premiumActiveTitle'),
                              style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: _accent),
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      AppLocalizations.of(context).t('premiumTitle'),
                      style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: _text),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      AppLocalizations.of(context)
                          .t('premiumSubtitle')
                          .toUpperCase(),
                      style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.6,
                          color: _accent.withOpacity(0.75)),
                    ),
                    const SizedBox(height: 16),
                    _buildCard(
                      icon: Icons.diamond,
                      title: _priceText(_billing.days30Product),
                      subtitle: l10n.t('subPeriod'),
                      desc: l10n.t('subDesc'),
                      product: _billing.days30Product,
                      highlight: false,
                    ),
                    const SizedBox(height: 10),
                    _buildCard(
                      icon: Icons.stars,
                      title: _priceText(_billing.foreverProduct),
                      subtitle: l10n.t('forever'),
                      desc: l10n.t('foreverDesc'),
                      product: _billing.foreverProduct,
                      highlight: true,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppLocalizations.of(context).t('legal'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 10,
                          height: 1.35,
                          color: _textMid.withOpacity(0.85)),
                    ),
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: _manageSubscription,
                      icon: const Icon(Icons.settings_outlined,
                          size: 16, color: _accent),
                      label: Text(l10n.t('manageSubscription'),
                          style: const TextStyle(fontSize: 12, color: _accent)),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: double.infinity,
                      height: 38,
                      child: OutlinedButton.icon(
                        onPressed: _restoring ? null : _restore,
                        icon: _restoring
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: _accent))
                            : const Icon(Icons.refresh,
                                size: 16, color: _accent),
                        label: Text(
                          _restoring ? l10n.t('restoring') : l10n.t('restore'),
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _accent),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: _accent.withOpacity(0.4), width: 1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Task 091: вход «Ввести код».
                    SizedBox(
                      width: double.infinity,
                      height: 38,
                      child: OutlinedButton.icon(
                        onPressed: _showCodeDialog,
                        icon: const Icon(Icons.key_outlined,
                            size: 16, color: _accent),
                        label: Text(
                          l10n.t('enterCode'),
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _accent),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                              color: _accent.withOpacity(0.4), width: 1),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String desc,
    required ProductDetails? product,
    required bool highlight,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: highlight
            ? Border.all(color: _accent.withOpacity(0.4), width: 1.5)
            : Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _accent, size: 22),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: _text)),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 12, color: _textMid)),
                ],
              ),
              const Spacer(),
              if (highlight)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                      AppLocalizations.of(context).t('best'),
                      style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: _accent)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(desc,
              style: const TextStyle(
                  fontSize: 12.5, color: _textMid, height: 1.35)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              onPressed: (_buying || product == null)
                  ? null
                  : () => _buy(product),
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    highlight ? _accent : _accent.withOpacity(0.15),
                foregroundColor: highlight ? _bg : _accent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: _buying
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: _bg))
                  : Text(
                      '${l10n.t('buy')} $title',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: highlight ? _bg : _accent,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
