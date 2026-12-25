import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';

// Core services & Theme
import 'core/bahasa.dart';
import 'core/theme/app_theme.dart';
import 'core/zona.dart';
import 'services/adzan_channel.dart';
import 'services/kabar_versi.dart';

// Models
import 'models/app_settings.dart';

// Providers
import 'providers/settings_provider.dart';
import 'providers/location_provider.dart';
import 'providers/prayer_provider.dart';

// Widgets
import 'widgets/particle_background.dart';
import 'widgets/sakura_islamic_backdrop.dart';
import 'widgets/loading_widget.dart';
import 'widgets/popup_donasi.dart';
import 'widgets/baris_kabar_versi.dart';

// Features
import 'features/home/clock_view.dart';
import 'features/compass/qibla_compass_view.dart';
import 'features/tasbih/tasbih_view.dart';
import 'features/settings/settings_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Bahasa ditentukan sisi native, sebelum ada teks yang tampil.
  await muatBahasa();

  // Request notification permission (Android 13+)
  await Permission.notification.request();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const AdzanMonokromApp());
}

class AdzanMonokromApp extends StatelessWidget {
  const AdzanMonokromApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => LocationProvider()),
        ChangeNotifierProvider(create: (_) => PrayerProvider()),
      ],
      child: ValueListenableBuilder<bool>(
        valueListenable: bahasaPohon,
        builder: (context, kunciBahasa, _) => Consumer2<SettingsProvider, PrayerProvider>(
          builder: (context, settingsProvider, prayerProvider, _) {
            final phase = resolvePrayerPhase(
              now: DateTime.now(),
              prayerTimes: prayerProvider.prayerTimes,
            );
            final themeData = AppThemes.buildTheme(
              themeId: settingsProvider.settings.themeId,
              phase: phase,
            );
            final tokens = themeData.extension<AppThemeTokens>() ?? AppThemes.monochromeTokens;

            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: tokens.systemOverlayStyle,
              child: MaterialApp(
                // Ganti bahasa = semua halaman dibangun ulang dari nol.
                key: ValueKey(kunciBahasa),
                title: 'Adzan Monokrom',
                debugShowCheckedModeBanner: false,
                theme: themeData,
                home: const HomePage(),
              ),
            );
          },
        ),
      ),
    );
  }
}

// ==================== HOME PAGE ====================
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin, WidgetsBindingObserver {
  // View Mode: 0 = Clock, 1 = Compass, 2 = Tasbih
  int _viewMode = 0;

  // Loading & Error States
  bool _isLoading = true;
  String? _errorMessage;

  // HomePage yang sedang memegang pendengar status adzan.
  static _HomePageState? _pendengar;

  // Live native Adzan playback status (for explicit in-app Stop banner)
  NativeAdzanStatus _adzanStatus = const NativeAdzanStatus(isPlaying: false);

  // Popup donasi menunggu sampai status adzan sudah diketahui
  final PopupDonasi _popupDonasi = PopupDonasi();
  bool _statusAdzanDiketahui = false;
  String? _versiBaru;

  // Animation Controllers
  late AnimationController _breathingController;
  late Animation<double> _breathingAnimation;

  // Page Controller for swipe navigation
  late PageController _pageController;

  @override
  void initState() {
    super.initState();

    // Daftarkan observer untuk memantau lifecycle aplikasi
    WidgetsBinding.instance.addObserver(this);

    // Dengarkan perubahan status AdzanService secara real-time (tanpa auto-stop!)
    _pendengar = this;
    AdzanChannel.setAdzanStateListener((status) {
      if (!mounted) return;
      setState(() => _adzanStatus = status);
      _perbaruiPopup();
    });
    _syncAdzanStatus();
    _cekVersi();

    _pageController = PageController(initialPage: _viewMode);
    _initBreathingAnimation();
    _initializeApp();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);

    // Saat aplikasi kembali ke foreground, sinkronkan status banner adzan
    // tanpa menghentikan suara adzan secara otomatis.
    if (state == AppLifecycleState.resumed) {
      _syncAdzanStatus();
    }
  }

  Future<void> _syncAdzanStatus() async {
    final status = await AdzanChannel.getAdzanStatus();
    if (!mounted) return;
    setState(() => _adzanStatus = status);
    _statusAdzanDiketahui = true;
    _perbaruiPopup();
  }

  /// Popup donasi tidak boleh menutupi tombol berhenti: ditutup selama adzan berbunyi.
  void _perbaruiPopup() {
    _popupDonasi.perbarui(
      context,
      boleh: !_isLoading && _errorMessage == null && _statusAdzanDiketahui && !_adzanStatus.isPlaying,
    );
  }

  Future<void> _cekVersi() async {
    final versi = await cekVersiBaru();
    if (!mounted || versi == null) return;
    setState(() => _versiBaru = versi);
  }

  Future<void> _stopActiveAdzan() async {
    await AdzanChannel.stopService();
    if (!mounted) return;
    setState(() => _adzanStatus = const NativeAdzanStatus(isPlaying: false));
    _perbaruiPopup();
  }

  void _initBreathingAnimation() {
    _breathingController = AnimationController(
      duration: const Duration(seconds: 4),
      vsync: this,
    )..repeat(reverse: true);

    _breathingAnimation = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _breathingController, curve: Curves.easeInOut),
    );
  }

  Future<void> _initializeApp() async {
    final settingsProvider = context.read<SettingsProvider>();
    final locationProvider = context.read<LocationProvider>();
    final prayerProvider = context.read<PrayerProvider>();

    try {
      // Load settings
      await settingsProvider.aturMetodeBawaan();
      await settingsProvider.loadSettings();
      final settings = settingsProvider.settings;

      // Request permissions and get location
      await locationProvider.requestPermissions();

      if (settings.useManualLocation) {
        locationProvider.setManualLocation(
          latitude: settings.manualLatitude,
          longitude: settings.manualLongitude,
          locationName: settings.manualLocationName,
        );
      } else {
        await locationProvider.getCurrentLocation();

        // If location failed, fallback to manual
        if (locationProvider.errorMessage != null) {
          locationProvider.setManualLocation(
            latitude: settings.manualLatitude,
            longitude: settings.manualLongitude,
            locationName: _namaCadangan(settings.manualLocationName),
          );
        }
      }

      // Calculate prayer times
      if (locationProvider.currentPosition != null) {
        prayerProvider.calculatePrayerTimes(
          latitude: locationProvider.currentPosition!.latitude,
          longitude: locationProvider.currentPosition!.longitude,
          settings: settings,
          zona: locationProvider.zona,
        );

        // Start timers
        prayerProvider.startCountdownTimer(
          latitude: locationProvider.currentPosition!.latitude,
          longitude: locationProvider.currentPosition!.longitude,
          settings: settings,
          zona: locationProvider.zona,
        );
        prayerProvider.startPrayerCheckTimer(settings);
      }

      // Fetch daily verse
      await prayerProvider.fetchDailyVerse();

      // Sync settings & schedule AlarmManager for prayer times
      if (locationProvider.currentPosition != null) {
        final pos = locationProvider.currentPosition!;
        if (settings.notificationEnabled) {
          await AdzanChannel.scheduleAdzan(
            latitude: pos.latitude,
            longitude: pos.longitude,
            settings: settings,
            zona: locationProvider.zona?.name ?? '',
          );
        } else {
          await AdzanChannel.cancelAdzan();
        }
      } else {
        debugPrint('AdzanMonokrom: currentPosition is NULL - scheduleAdzan skipped');
      }

      if (!mounted) return;
      setState(() => _isLoading = false);
      _perbaruiPopup();
    } catch (e) {
      debugPrint('Init error: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _openSettings() async {
    final settingsProvider = context.read<SettingsProvider>();
    final locationProvider = context.read<LocationProvider>();
    final prayerProvider = context.read<PrayerProvider>();
    final previousUseManual = settingsProvider.settings.useManualLocation;
    final currentPhase = resolvePrayerPhase(
      now: DateTime.now(),
      prayerTimes: prayerProvider.prayerTimes,
    );

    final result = await Navigator.push<AppSettings>(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsPage(
          settings: settingsProvider.settings,
          currentPhase: currentPhase,
        ),
      ),
    );

    if (!mounted) return;
    if (result != null && bahasaPohon.value != inggris) {
      await settingsProvider.updateSettings(result);
      // HomePage baru memuat ulang semuanya: teks, lokasi, ayat, dan jadwal adzan.
      bahasaPohon.value = inggris;
      return;
    }
    _perbaruiPopup();
    if (result == null) return;

    await settingsProvider.updateSettings(result);

    // Handle location mode change (manual <-> GPS)
    if (result.useManualLocation) {
      locationProvider.setManualLocation(
        latitude: result.manualLatitude,
        longitude: result.manualLongitude,
        locationName: result.manualLocationName,
      );
    } else if (previousUseManual || locationProvider.currentPosition == null) {
      await locationProvider.getCurrentLocation();
      if (locationProvider.errorMessage != null) {
        locationProvider.setManualLocation(
          latitude: result.manualLatitude,
          longitude: result.manualLongitude,
          locationName: _namaCadangan(result.manualLocationName),
        );
      }
    }

    // Recalculate prayer times, refresh timers, & resync native alarms
    if (locationProvider.currentPosition != null) {
      final pos = locationProvider.currentPosition!;
      prayerProvider.calculatePrayerTimes(
        latitude: pos.latitude,
        longitude: pos.longitude,
        settings: result,
        zona: locationProvider.zona,
      );
      prayerProvider.startCountdownTimer(
        latitude: pos.latitude,
        longitude: pos.longitude,
        settings: result,
        zona: locationProvider.zona,
      );
      prayerProvider.startPrayerCheckTimer(result);

      if (result.notificationEnabled) {
        await AdzanChannel.scheduleAdzan(
          latitude: pos.latitude,
          longitude: pos.longitude,
          settings: result,
          zona: locationProvider.zona?.name ?? '',
        );
      } else {
        await AdzanChannel.cancelAdzan();
      }
    }
  }

  @override
  void dispose() {
    // Lepas observer & listener status adzan saat widget dihancurkan.
    // Saat ganti bahasa, HomePage baru sudah memasang pendengarnya sebelum yang lama dibuang.
    if (identical(_pendengar, this)) {
      _pendengar = null;
      AdzanChannel.setAdzanStateListener(null);
    }
    WidgetsBinding.instance.removeObserver(this);
    _breathingController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);

    return Scaffold(
      backgroundColor: tokens.backgroundTop,
      body: Stack(
        children: [
          // Layer 0: Adaptive Gradient Background
          AnimatedContainer(
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeInOut,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [tokens.backgroundTop, tokens.backgroundBottom],
              ),
            ),
          ),

          // Layer 1: Floating Particles (Monochrome) or Falling Sakura Petals (Sakura Islamic)
          if (tokens.isSakura)
            const SakuraPetalBackground()
          else
            const ParticleBackground(),

          // Layer 1.5: Minimalist Japanese Branch + Islamic Rub el Hizb Vector Ornament
          if (tokens.isSakura)
            SakuraIslamicOrnament(breathingAnimation: _breathingAnimation),

          // Layer 2: Breathing Gradient Glow
          AnimatedBuilder(
            animation: _breathingAnimation,
            builder: (context, child) {
              final glowAlpha = tokens.isSakura
                  ? (tokens.isDark ? 36 : 48) * _breathingAnimation.value
                  : 25 * _breathingAnimation.value;
              return Center(
                child: Container(
                  width: MediaQuery.sizeOf(context).width * 0.8,
                  height: MediaQuery.sizeOf(context).width * 0.8,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        tokens.breathingGlow.withAlpha(glowAlpha.round()),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),

          // Main Content
          SafeArea(
            child: _isLoading
                ? const Center(child: LoadingWidget())
                : _errorMessage != null
                    ? _buildErrorView(tokens)
                    : _buildMainContent(tokens),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView(AppThemeTokens tokens) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: tokens.textMuted),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: tokens.bodyStyle(
                color: tokens.textSecondary,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _errorMessage = null;
                });
                _initializeApp();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.surfaceElevated,
                foregroundColor: tokens.textPrimary,
              ),
              child: Text(t('Coba Lagi', 'Try again')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent(AppThemeTokens tokens) {
    return Consumer3<SettingsProvider, LocationProvider, PrayerProvider>(
      builder: (context, settingsProvider, locationProvider, prayerProvider, _) {
        return Column(
          children: [
            // Header
            _buildHeader(tokens, locationProvider, prayerProvider),

            // Live Adzan Playing Banner (explicit user-controlled stop)
            if (_adzanStatus.isPlaying) _buildAdzanPlayingBanner(tokens),

            if (_versiBaru != null && !_adzanStatus.isPlaying)
              BarisKabarVersi(
                versi: _versiBaru!,
                onTutup: () {
                  tutupKabarVersi(_versiBaru!);
                  setState(() => _versiBaru = null);
                },
              ),

            // Main View - PageView for swipe navigation
            Expanded(
              child: ClipRect(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() => _viewMode = index);
                  },
                  children: [
                    // View 0: Clock with Daily Verse
                    Column(
                      children: [
                        Expanded(
                          child: ClockView(
                            key: const ValueKey('clock'),
                            nextPrayer: prayerProvider.nextPrayer,
                            countdown: prayerProvider.countdown,
                          ),
                        ),
                        // Daily Verse Widget inside clock view
                        _buildDailyVerseWidget(tokens, prayerProvider),
                      ],
                    ),
                    // View 1: Compass
                    QiblaCompassView(
                      key: const ValueKey('compass'),
                      currentPosition: locationProvider.currentPosition,
                      vibrationEnabled: settingsProvider.settings.vibrationEnabled,
                    ),
                    // View 2: Tasbih
                    TasbihView(
                      key: const ValueKey('tasbih'),
                      count: prayerProvider.tasbihCount,
                      target: prayerProvider.tasbihTarget,
                      onTap: () => prayerProvider.incrementTasbih(settingsProvider.settings),
                      onReset: prayerProvider.resetTasbih,
                    ),
                  ],
                ),
              ),
            ),

            // Prayer Times Footer
            _buildPrayerTimesFooter(tokens, locationProvider, prayerProvider),
          ],
        );
      },
    );
  }

  Widget _buildAdzanPlayingBanner(AppThemeTokens tokens) {
    final rawName = _adzanStatus.prayerName.trim();
    final isTest = rawName.toLowerCase().contains('tes');
    final nama = namaSholat(rawName).toUpperCase();
    final label = isTest
        ? t('TES ADZAN DIPUTAR', 'TEST ADHAN PLAYING')
        : rawName.isNotEmpty
            ? t('ADZAN $nama', '$nama ADHAN')
            : t('ADZAN BERKUMANDANG', 'ADHAN PLAYING');

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.surfaceElevated.withAlpha(tokens.isDark ? 235 : 245),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.accent.withAlpha(180), width: 1.2),
      ),
      child: Row(
        children: [
          Icon(Icons.volume_up_rounded, color: tokens.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: tokens.headingStyle(
                color: tokens.textPrimary,
                fontSize: 11.5,
                letterSpacing: 1.4,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: _stopActiveAdzan,
            icon: const Icon(Icons.stop_circle_rounded, size: 17, color: Colors.redAccent),
            label: Text(
              t('HENTIKAN', 'STOP'),
              style: tokens.headingStyle(
                color: Colors.redAccent,
                fontSize: 11,
                letterSpacing: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor: Colors.redAccent.withAlpha(28),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(
    AppThemeTokens tokens,
    LocationProvider locationProvider,
    PrayerProvider prayerProvider,
  ) {
    final subtitleText = tokens.isSakura && tokens.phaseLabel.isNotEmpty
        ? '${prayerProvider.hijriDate}${inggris ? '\n' : '  •  '}${tokens.labelSuasana}'
        : prayerProvider.hijriDate;
    final gayaTanggal = tokens.bodyStyle(
      color: tokens.textSecondary,
      fontSize: 11.5,
      letterSpacing: inggris ? 0.5 : (tokens.isSakura ? 0.6 : 1.5),
    );
    final sekarang = DateTime.now();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: [
          // Location & Date
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 14,
                      color: tokens.isSakura ? tokens.accent : tokens.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        locationProvider.locationName,
                        style: tokens.headingStyle(
                          color: tokens.textPrimary,
                          fontSize: tokens.isSakura ? 15 : 14,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitleText,
                  style: gayaTanggal,
                  // Tanggal Hijriah versi Inggris lebih panjang: di layar 360 dp boleh turun baris.
                  maxLines: inggris ? 3 : 1,
                  overflow: TextOverflow.ellipsis,
                ),
                // Kota yang dipilih beda jam dari HP.
                if (bedaJam(locationProvider.zona, sekarang))
                  Text(
                    _teksJamSetempat(jamDi(locationProvider.zona, sekarang)),
                    style: gayaTanggal,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),

          // View Mode Buttons & Settings
          Row(
            children: [
              _buildModeButton(tokens, 0, Icons.access_time_rounded),
              _buildModeButton(tokens, 1, Icons.explore_rounded),
              _buildModeButton(tokens, 2, Icons.radio_button_unchecked),
              const SizedBox(width: 8),
              // Settings Button
              GestureDetector(
                onTap: _openSettings,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.surface.withAlpha(tokens.isDark ? 150 : 210),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: tokens.border),
                  ),
                  child: Icon(
                    Icons.settings_rounded,
                    size: 22,
                    color: tokens.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModeButton(AppThemeTokens tokens, int mode, IconData icon) {
    final isActive = _viewMode == mode;
    return GestureDetector(
      onTap: () {
        _pageController.animateToPage(
          mode,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isActive ? tokens.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? tokens.borderStrong : Colors.transparent,
          ),
        ),
        child: Icon(
          icon,
          size: 22,
          color: isActive ? tokens.accent : tokens.textMuted,
        ),
      ),
    ).animate(target: isActive ? 1 : 0).scaleXY(begin: 1.0, end: 1.1, duration: 200.ms);
  }

  Widget _buildDailyVerseWidget(AppThemeTokens tokens, PrayerProvider prayerProvider) {
    if (prayerProvider.dailyVerse.isEmpty) return const SizedBox();

    return GestureDetector(
      onTap: prayerProvider.fetchDailyVerse,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: tokens.isSakura
              ? tokens.surface.withAlpha(tokens.isDark ? 130 : 205)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.border),
        ),
        child: Column(
          children: [
            if (tokens.isSakura) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(width: 28, height: 1, color: tokens.borderStrong),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.auto_awesome,
                      size: 12,
                      color: tokens.accent,
                    ),
                  ),
                  Container(width: 28, height: 1, color: tokens.borderStrong),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Text(
              prayerProvider.dailyVerse,
              textAlign: TextAlign.center,
              style: tokens.arabicStyle(
                color: tokens.textPrimary,
                fontSize: 20,
                height: 2,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              prayerProvider.dailyVerseTranslation,
              textAlign: TextAlign.center,
              style: tokens.bodyStyle(
                color: tokens.textSecondary,
                fontSize: 13,
                fontStyle: FontStyle.italic,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  prayerProvider.dailyVerseSource,
                  style: tokens.headingStyle(
                    color: tokens.textMuted,
                    fontSize: 11,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.refresh_rounded,
                  size: 14,
                  color: tokens.textMuted.withAlpha(160),
                ),
              ],
            ),
          ],
        ),
      )
          .animate()
          .fadeIn(duration: 600.ms)
          .slideY(begin: 0.1, end: 0, duration: 600.ms),
    );
  }

  /// Versi Inggris ikut format jam HP; versi Indonesia tetap 24 jam.
  DateFormat _formatJam() => inggris && !MediaQuery.alwaysUse24HourFormatOf(context)
      ? DateFormat('h:mm a', lokal)
      : DateFormat('HH:mm');

  String _teksJamSetempat(DateTime saat) {
    // Spasi tak terputus: di layar sempit "PM" tidak turun sendirian.
    final jam = _formatJam().format(saat).replaceAll(' ', '\u00A0');
    return t('Jam setempat $jam', 'Local time $jam');
  }

  Widget _buildPrayerTimesFooter(
    AppThemeTokens tokens,
    LocationProvider locationProvider,
    PrayerProvider prayerProvider,
  ) {
    if (prayerProvider.prayerTimes == null) return const SizedBox();

    final prayers = [
      {'name': 'Imsak', 'time': prayerProvider.prayerTimes!.fajr.subtract(const Duration(minutes: 10))},
      {'name': 'Subuh', 'time': prayerProvider.prayerTimes!.fajr},
      {'name': 'Terbit', 'time': prayerProvider.prayerTimes!.sunrise},
      {'name': 'Dzuhur', 'time': prayerProvider.prayerTimes!.dhuhr},
      {'name': 'Ashar', 'time': prayerProvider.prayerTimes!.asr},
      {'name': 'Maghrib', 'time': prayerProvider.prayerTimes!.maghrib},
      {'name': 'Isya', 'time': prayerProvider.prayerTimes!.isha},
    ].map((p) => {'name': p['name']!, 'time': jamDi(locationProvider.zona, p['time'] as DateTime)}).toList();

    final formatJam = _formatJam();

    const itemWidth = 75.0;
    const itemMargin = 8.0;
    final totalWidth = prayers.length * (itemWidth + itemMargin);

    return Container(
      height: 90,
      margin: const EdgeInsets.only(bottom: 8),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final shouldCenter = totalWidth <= constraints.maxWidth;

          if (shouldCenter) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: prayers.map((prayer) {
                return _buildPrayerTimeItem(tokens, prayer, prayerProvider.nextPrayer, formatJam);
              }).toList(),
            );
          } else {
            return ShaderMask(
              shaderCallback: (Rect bounds) {
                return const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Colors.white, Colors.white, Colors.white, Colors.transparent],
                  stops: [0.0, 0.1, 0.9, 1.0],
                ).createShader(bounds);
              },
              blendMode: BlendMode.dstIn,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: prayers.length,
                itemBuilder: (context, index) {
                  return _buildPrayerTimeItem(tokens, prayers[index], prayerProvider.nextPrayer, formatJam);
                },
              ),
            );
          }
        },
      ),
    );
  }

  Widget _buildPrayerTimeItem(
    AppThemeTokens tokens,
    Map<String, dynamic> prayer,
    String nextPrayer,
    DateFormat formatJam,
  ) {
    final isActive = prayer['name'] == nextPrayer;
    final time = prayer['time'] as DateTime;

    return Container(
      width: 75,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: isActive
            ? tokens.surfaceElevated.withAlpha(tokens.isDark ? 210 : 240)
            : tokens.surface.withAlpha(tokens.isDark ? 120 : 190),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? tokens.accent : tokens.border,
          width: isActive ? 1.2 : 1,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            namaSholat(prayer['name'] as String),
            style: tokens.headingStyle(
              color: isActive ? tokens.accent : tokens.textSecondary,
              fontSize: 11,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          // "12:34 PM" lebih lebar dari "12:34": dikecilkan kalau nggak muat.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatJam.format(time),
              style: tokens.bodyStyle(
                color: isActive ? tokens.textPrimary : tokens.textSecondary,
                fontSize: 15,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ).animate(target: isActive ? 1 : 0).scaleXY(begin: 1.0, end: 1.05, duration: 300.ms);
  }
}

/// GPS gagal: jadwalnya pakai lokasi cadangan, jadi namanya harus bilang begitu.
String _namaCadangan(String nama) => t('GPS mati: $nama', 'GPS off: $nama');
