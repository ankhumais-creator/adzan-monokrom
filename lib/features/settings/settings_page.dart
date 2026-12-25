import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';

import '../../core/bahasa.dart';
import '../../core/theme/app_theme.dart';
import '../../models/app_settings.dart';
import '../../services/adzan_channel.dart';
import '../../services/kabar_versi.dart';
import '../../services/tautan.dart';
import '../../widgets/sakura_islamic_backdrop.dart';
import 'notification_settings_section.dart';

/// Settings page for app configuration with live theme & 4-phase Sakura preview
/// plus native Adzan alarm test controls.
class SettingsPage extends StatefulWidget {
  final AppSettings settings;
  final PrayerPhase currentPhase;

  const SettingsPage({
    super.key,
    required this.settings,
    this.currentPhase = PrayerPhase.night,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> with SingleTickerProviderStateMixin {
  late AppSettings _settings;
  PrayerPhase? _previewPhaseOverride; // null = Auto (follows widget.currentPhase)
  bool _isTestingAdzan = false;
  String _bahasa = pilihanBahasa;
  late final AnimationController _previewBreathController;
  late final Animation<double> _previewBreathAnimation;

  @override
  void initState() {
    super.initState();
    _settings = widget.settings.copyWith();
    _previewBreathController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat(reverse: true);
    _previewBreathAnimation = Tween<double>(begin: 0.35, end: 0.65).animate(
      CurvedAnimation(parent: _previewBreathController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    if (_isTestingAdzan) {
      AdzanChannel.stopService();
    }
    _previewBreathController.dispose();
    super.dispose();
  }

  Future<void> _toggleTestAdzan() async {
    if (_isTestingAdzan) {
      await AdzanChannel.stopService();
      if (mounted) {
        setState(() => _isTestingAdzan = false);
      }
      return;
    }

    final started = await AdzanChannel.testAdzan(settings: _settings);
    if (!mounted) return;

    if (started) {
      setState(() => _isTestingAdzan = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t(
            'Tes Adzan lagi jalan. Bisa dihentikan dari sini atau dari notifikasi.',
            'Test adhan is playing. Stop it here or from the notification.',
          )),
          duration: Duration(seconds: 3),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t('Tes Adzan cuma bisa di HP Android.', 'Test adhan only works on Android phones.')),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectivePhase = _previewPhaseOverride ?? widget.currentPhase;
    final previewTheme = AppThemes.buildTheme(
      themeId: _settings.themeId,
      phase: effectivePhase,
    );
    final tokens = previewTheme.extension<AppThemeTokens>() ?? AppThemes.monochromeTokens;

    return Theme(
      data: previewTheme,
      child: AnnotatedRegion(
        value: tokens.systemOverlayStyle,
        child: Scaffold(
          backgroundColor: tokens.backgroundTop,
          appBar: AppBar(
            backgroundColor: tokens.surface,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios, color: tokens.textPrimary),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              t('PENGATURAN', 'SETTINGS'),
              style: tokens.headingStyle(
                color: tokens.textPrimary,
                fontSize: 16,
                letterSpacing: 4,
                fontWeight: tokens.isSakura ? FontWeight.w500 : FontWeight.w300,
              ),
            ),
            centerTitle: true,
            actions: [
              TextButton(
                onPressed: () async {
                  if (_bahasa != pilihanBahasa) await gantiBahasa(_bahasa);
                  if (context.mounted) Navigator.pop(context, _settings);
                },
                child: Text(
                  t('SIMPAN', 'SAVE'),
                  style: tokens.headingStyle(
                    color: tokens.accent,
                    fontSize: 12,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          body: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [tokens.backgroundTop, tokens.backgroundBottom],
              ),
            ),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Theme Section
                _buildSectionTitle(tokens, t('TEMA TAMPILAN', 'THEME')),
                const SizedBox(height: 12),
                _buildThemeSelector(tokens),
                if (_settings.themeId == AppThemeIds.sakuraIslamic) ...[
                  const SizedBox(height: 8),
                  _buildPhasePreviewPanel(tokens),
                ],

                const SizedBox(height: 24),

                // Calculation Method Section
                _buildSectionTitle(tokens, t('METODE PERHITUNGAN', 'CALCULATION METHOD')),
                const SizedBox(height: 12),
                _buildDropdownCard(
                  tokens: tokens,
                  value: _settings.calculationMethod,
                  items: AppSettings.calculationMethods,
                  onChanged: (value) {
                    setState(() => _settings.calculationMethod = value!);
                  },
                ),

                const SizedBox(height: 24),

                // Madhab Section
                _buildSectionTitle(tokens, t('MAZHAB (WAKTU ASHAR)', 'ASR TIME')),
                const SizedBox(height: 12),
                _buildDropdownCard(
                  tokens: tokens,
                  value: _settings.madhab,
                  items: AppSettings.madhabs,
                  onChanged: (value) {
                    setState(() => _settings.madhab = value!);
                  },
                ),

                const SizedBox(height: 24),

                // Sound & Vibration Section
                _buildSectionTitle(tokens, t('SUARA & GETAR', 'SOUND & VIBRATION')),
                const SizedBox(height: 12),
                _buildSettingsCard(tokens, [
                  _buildSwitchTile(
                    tokens: tokens,
                    icon: Icons.volume_up_rounded,
                    title: t('Suara Adzan', 'Adhan sound'),
                    subtitle: t('Putar suara adzan pas waktu sholat', 'Play the adhan at prayer time'),
                    value: _settings.adzanSoundEnabled,
                    onChanged: (value) {
                      setState(() => _settings.adzanSoundEnabled = value);
                    },
                  ),
                  if (_settings.adzanSoundEnabled) ...[
                    Divider(color: tokens.border, height: 1),
                    _buildSliderTile(
                      tokens: tokens,
                      icon: Icons.tune_rounded,
                      title: t('Volume Adzan', 'Adhan volume'),
                      value: _settings.adzanVolume.toDouble(),
                      onChanged: (value) {
                        setState(() => _settings.adzanVolume = value.round());
                      },
                    ),
                  ],
                  Divider(color: tokens.border, height: 1),
                  _buildSwitchTile(
                    tokens: tokens,
                    icon: Icons.vibration_rounded,
                    title: t('Getar', 'Vibration'),
                    subtitle: t('Aktifkan getar pas adzan, kompas, dan tasbih', 'Vibrate for adhan, compass, and tasbih'),
                    value: _settings.vibrationEnabled,
                    onChanged: (value) {
                      setState(() => _settings.vibrationEnabled = value);
                    },
                  ),
                  if (!kIsWeb) ...[
                    Divider(color: tokens.border, height: 1),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _toggleTestAdzan,
                          icon: Icon(
                            _isTestingAdzan
                                ? Icons.stop_circle_rounded
                                : Icons.play_circle_outline_rounded,
                            size: 20,
                            color: _isTestingAdzan ? Colors.redAccent : tokens.accent,
                          ),
                          label: Text(
                            _isTestingAdzan
                                ? t('HENTIKAN TES ADZAN', 'STOP TEST ADHAN')
                                : t('TES ADZAN & NOTIFIKASI', 'TEST ADHAN & ALERT'),
                            style: tokens.headingStyle(
                              color: _isTestingAdzan ? Colors.redAccent : tokens.accent,
                              fontSize: 12,
                              letterSpacing: 1.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            side: BorderSide(
                              color: _isTestingAdzan
                                  ? Colors.redAccent.withAlpha(160)
                                  : tokens.borderStrong,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ]),

                const SizedBox(height: 24),

                // Notification Section
                _buildSectionTitle(tokens, t('NOTIFIKASI', 'NOTIFICATIONS')),
                const SizedBox(height: 12),
                _buildSettingsCard(tokens, [
                  _buildSwitchTile(
                    tokens: tokens,
                    icon: Icons.notifications_rounded,
                    title: t('Notifikasi Waktu Sholat', 'Prayer time alerts'),
                    subtitle: t('Tampilkan notifikasi pas waktu sholat', 'Show a notification at prayer time'),
                    value: _settings.notificationEnabled,
                    onChanged: (value) {
                      setState(() => _settings.notificationEnabled = value);
                    },
                  ),
                ]),
                if (!kIsWeb && _settings.notificationEnabled) ...[
                  const SizedBox(height: 12),
                  const NotificationSettingsSection(),
                ],

                const SizedBox(height: 24),

                // Location Section
                _buildSectionTitle(tokens, t('LOKASI', 'LOCATION')),
                const SizedBox(height: 12),
                _buildSettingsCard(tokens, [
                  _buildSwitchTile(
                    tokens: tokens,
                    icon: Icons.location_on_rounded,
                    title: t('Lokasi Manual', 'Manual location'),
                    subtitle: t('Pakai lokasi pilihan, bukan GPS', 'Use a place you pick, not GPS'),
                    value: _settings.useManualLocation,
                    onChanged: (value) {
                      setState(() => _settings.useManualLocation = value);
                    },
                  ),
                  if (_settings.useManualLocation) ...[
                    Divider(color: tokens.border, height: 1),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('Lokasi Saat Ini', 'Current location'),
                            style: tokens.bodyStyle(color: tokens.textMuted, fontSize: 11),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _settings.manualLocationName,
                            style: tokens.bodyStyle(
                              color: tokens.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${_settings.manualLatitude.toStringAsFixed(4)}, ${_settings.manualLongitude.toStringAsFixed(4)}',
                            style: tokens.bodyStyle(color: tokens.textMuted, fontSize: 12),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => _showLocationSearchDialog(context, tokens),
                            icon: const Icon(Icons.search, size: 18),
                            label: Text(t('CARI LOKASI', 'FIND LOCATION')),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: tokens.surfaceElevated,
                              foregroundColor: tokens.textPrimary,
                              minimumSize: const Size(double.infinity, 48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ]),

                const SizedBox(height: 24),

                // Language Section
                _buildSectionTitle(tokens, t('BAHASA', 'LANGUAGE')),
                const SizedBox(height: 12),
                _buildDropdownCard(
                  tokens: tokens,
                  value: _bahasa,
                  items: [
                    {'id': 'auto', 'name': t('Otomatis', 'Automatic')},
                    {'id': 'id', 'name': 'Indonesia'},
                    {'id': 'en', 'name': 'English'},
                  ],
                  onChanged: (value) {
                    setState(() => _bahasa = value!);
                  },
                ),

                const SizedBox(height: 32),

                // Support Section. Donasi cuma lewat QRIS, jadi nggak ditawarkan di versi Inggris.
                _buildSectionTitle(tokens, t('DUKUNG PENGEMBANG', 'FEEDBACK')),
                const SizedBox(height: 12),
                _buildSettingsCard(tokens, [
                  if (!inggris) ...[
                    _buildLinkTile(tokens, Icons.volunteer_activism_outlined, 'Dukung pakai donasi', alamatDukung),
                    Divider(color: tokens.border, height: 1),
                  ],
                  _buildLinkTile(tokens, Icons.chat_bubble_outline, t('Kirim saran', 'Send feedback'), alamatSaran(versiAplikasi)),
                ]),

                const SizedBox(height: 32),

                // About Section
                _buildSectionTitle(tokens, t('TENTANG', 'ABOUT')),
                const SizedBox(height: 12),
                _buildSettingsCard(tokens, [
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: tokens.surfaceElevated,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.info_outline, color: tokens.textSecondary, size: 20),
                    ),
                    title: Text(
                      'Adzan Monokrom',
                      style: tokens.bodyStyle(color: tokens.textPrimary, fontSize: 14),
                    ),
                    subtitle: Text(
                      t('Versi $versiAplikasi', 'Version $versiAplikasi'),
                      style: tokens.bodyStyle(color: tokens.textMuted, fontSize: 12),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThemeSelector(AppThemeTokens activeTokens) {
    return Column(
      children: AppSettings.availableThemes.map((theme) {
        final id = theme['id']!;
        final isSelected = _settings.themeId == id;
        final isSakuraCard = id == AppThemeIds.sakuraIslamic;

        final swatches = isSakuraCard
            ? const [
                Color(0xFFFFF8FA), // Haru Daylight
                Color(0xFFF6A9BE), // Sakura Pink
                Color(0xFF3F1D2E), // Yuyake Sunset
                Color(0xFF0A060E), // Yozakura Night
              ]
            : const [
                Color(0xFF000000),
                Color(0xFF1A1A1A),
                Color(0xFF777777),
                Color(0xFFFFFFFF),
              ];

        return GestureDetector(
          onTap: () {
            setState(() {
              _settings.themeId = id;
              if (id != AppThemeIds.sakuraIslamic) {
                _previewPhaseOverride = null;
              }
            });
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isSelected ? activeTokens.surfaceElevated : activeTokens.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? activeTokens.accent : activeTokens.border,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                // Palette Swatch Cluster
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: isSakuraCard ? const Color(0xFF1A0F23) : const Color(0xFF000000),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSakuraCard
                          ? const Color(0x80F6A9BE)
                          : const Color(0x33FFFFFF),
                    ),
                  ),
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 3,
                    crossAxisSpacing: 3,
                    physics: const NeverScrollableScrollPhysics(),
                    children: swatches
                        .map(
                          (color) => Container(
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              theme['name']!,
                              style: activeTokens.headingStyle(
                                color: activeTokens.textPrimary,
                                fontSize: 14,
                                letterSpacing: 0.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (isSakuraCard && isSelected) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: activeTokens.accent.withAlpha(35),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                activeTokens.labelSuasana,
                                style: activeTokens.bodyStyle(
                                  color: activeTokens.accent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        theme['description']!,
                        style: activeTokens.bodyStyle(
                          color: activeTokens.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                  color: isSelected ? activeTokens.accent : activeTokens.textMuted,
                  size: 22,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPhasePreviewPanel(AppThemeTokens tokens) {
    final phaseChoices = <({PrayerPhase? phase, String label})>[
      (phase: null, label: 'Auto'),
      (phase: PrayerPhase.fajr, label: t('Fajar', 'Dawn')),
      (phase: PrayerPhase.daylight, label: t('Siang', 'Day')),
      (phase: PrayerPhase.maghrib, label: t('Senja', 'Dusk')),
      (phase: PrayerPhase.night, label: t('Malam', 'Night')),
    ];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome, size: 14, color: tokens.accent),
              const SizedBox(width: 6),
              Text(
                t('COBA 4 SUASANA', 'PREVIEW 4 LOOKS'),
                style: tokens.headingStyle(
                  color: tokens.textSecondary,
                  fontSize: 11,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: phaseChoices.map((choice) {
              final selected = _previewPhaseOverride == choice.phase;
              return GestureDetector(
                onTap: () => setState(() => _previewPhaseOverride = choice.phase),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected ? tokens.accent : tokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected ? tokens.accent : tokens.border,
                    ),
                  ),
                  child: Text(
                    choice.label,
                    style: tokens.bodyStyle(
                      color: selected
                          ? (tokens.isDark ? const Color(0xFF1A0F23) : Colors.white)
                          : tokens.textSecondary,
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          // Compact live Sakura canvas preview card
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              height: 124,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [tokens.backgroundTop, tokens.backgroundBottom],
                ),
                border: Border.all(color: tokens.borderStrong),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  const Positioned.fill(child: SakuraPetalBackground()),
                  Positioned.fill(
                    child: SakuraIslamicOrnament(
                      breathingAnimation: _previewBreathAnimation,
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          tokens.labelSuasana.toUpperCase(),
                          style: tokens.headingStyle(
                            color: tokens.accent,
                            fontSize: 11,
                            letterSpacing: 3,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '04:32:15',
                          style: tokens.displayTimeStyle(
                            color: tokens.textPrimary,
                            fontSize: 28,
                            letterSpacing: 3,
                          ),
                        ),
                        Text(
                          'حَيَّ عَلَى الصَّلَاةِ',
                          style: tokens.arabicStyle(
                            color: tokens.textSecondary,
                            fontSize: 16,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            t(
              'Ini cuma contoh tampilan. Kalau disimpan, temanya ganti otomatis ikut waktu sholat.',
              'Just a preview. Once saved, the theme changes with prayer times.',
            ),
            style: tokens.bodyStyle(
              color: tokens.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkTile(AppThemeTokens tokens, IconData icon, String title, String alamat) {
    return ListTile(
      onTap: () => bukaTautan(alamat),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: tokens.textSecondary, size: 20),
      ),
      title: Text(title, style: tokens.bodyStyle(color: tokens.textPrimary, fontSize: 14)),
      trailing: Icon(Icons.open_in_new, color: tokens.textMuted, size: 18),
    );
  }

  Widget _buildSectionTitle(AppThemeTokens tokens, String title) {
    return Text(
      title,
      style: tokens.headingStyle(
        color: tokens.textMuted,
        fontSize: 11,
        letterSpacing: 2,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildDropdownCard({
    required AppThemeTokens tokens,
    required String value,
    required List<Map<String, String>> items,
    required void Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: tokens.surfaceElevated,
          icon: Icon(Icons.keyboard_arrow_down, color: tokens.textMuted),
          style: tokens.bodyStyle(color: tokens.textPrimary, fontSize: 14),
          items: items.map((item) {
            return DropdownMenuItem<String>(
              value: item['id'],
              child: Text(item['name']!),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(AppThemeTokens tokens, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.border),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSwitchTile({
    required AppThemeTokens tokens,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required void Function(bool) onChanged,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: tokens.surfaceElevated,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: tokens.accent, size: 20),
      ),
      title: Text(
        title,
        style: tokens.bodyStyle(color: tokens.textPrimary, fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        style: tokens.bodyStyle(color: tokens.textMuted, fontSize: 12),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.accent;
          }
          return tokens.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return tokens.accent.withAlpha(90);
          }
          return tokens.border;
        }),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }

  Widget _buildSliderTile({
    required AppThemeTokens tokens,
    required IconData icon,
    required String title,
    required double value,
    required void Function(double) onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: tokens.surfaceElevated,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: tokens.accent, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: tokens.bodyStyle(color: tokens.textPrimary, fontSize: 14),
                    ),
                    Text(
                      '${value.round()}%',
                      style: tokens.bodyStyle(color: tokens.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: tokens.accent,
                    inactiveTrackColor: tokens.borderStrong,
                    thumbColor: tokens.accent,
                    overlayColor: tokens.accent.withAlpha(50),
                    trackHeight: 2,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  ),
                  child: Slider(
                    value: value,
                    min: 0,
                    max: 100,
                    onChanged: onChanged,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showLocationSearchDialog(BuildContext context, AppThemeTokens tokens) {
    final searchController = TextEditingController();
    List<Location> searchResults = [];
    bool isSearching = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: tokens.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                t('CARI LOKASI', 'FIND LOCATION'),
                style: tokens.headingStyle(
                  color: tokens.textPrimary,
                  fontSize: 16,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w400,
                ),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: searchController,
                      style: tokens.bodyStyle(color: tokens.textPrimary),
                      decoration: InputDecoration(
                        hintText: t('Ketik nama kota...', 'Type a city name...'),
                        hintStyle: tokens.bodyStyle(color: tokens.textMuted),
                        prefixIcon: Icon(Icons.search, color: tokens.textMuted),
                        suffixIcon: isSearching
                            ? Padding(
                                padding: const EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: tokens.accent,
                                  ),
                                ),
                              )
                            : null,
                        filled: true,
                        fillColor: tokens.surfaceElevated,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onSubmitted: (value) async {
                        if (value.trim().isEmpty) return;
                        setDialogState(() => isSearching = true);
                        try {
                          final locations = await locationFromAddress(value);
                          setDialogState(() {
                            searchResults = locations;
                            isSearching = false;
                          });
                        } catch (e) {
                          setDialogState(() {
                            searchResults = [];
                            isSearching = false;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    if (searchResults.isNotEmpty)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 300),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: searchResults.length,
                          itemBuilder: (context, index) {
                            final loc = searchResults[index];
                            return FutureBuilder<List<Placemark>>(
                              future: placemarkFromCoordinates(loc.latitude, loc.longitude),
                              builder: (context, snapshot) {
                                String locationName =
                                    '${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}';
                                if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                                  final place = snapshot.data!.first;
                                  locationName =
                                      '${place.locality ?? place.subAdministrativeArea ?? place.administrativeArea ?? 'Unknown'}, ${place.country ?? ''}';
                                }
                                return ListTile(
                                  leading: Icon(Icons.location_on, color: tokens.accent),
                                  title: Text(
                                    locationName,
                                    style: tokens.bodyStyle(color: tokens.textPrimary, fontSize: 14),
                                  ),
                                  subtitle: Text(
                                    '${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}',
                                    style: tokens.bodyStyle(color: tokens.textMuted, fontSize: 12),
                                  ),
                                  onTap: () {
                                    setState(() {
                                      _settings.manualLatitude = loc.latitude;
                                      _settings.manualLongitude = loc.longitude;
                                      _settings.manualLocationName = locationName;
                                    });
                                    Navigator.pop(context);
                                  },
                                );
                              },
                            );
                          },
                        ),
                      ),
                    if (searchResults.isEmpty && !isSearching)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          t('Ketik nama kota lalu pencet Enter buat cari', 'Type a city name, then press Enter'),
                          style: tokens.bodyStyle(color: tokens.textMuted, fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    t('BATAL', 'CANCEL'),
                    style: tokens.bodyStyle(color: tokens.textSecondary),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
