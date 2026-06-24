import 'widgets/boiling_pot.dart';
import 'about_page.dart';
import 'settings_page.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:google_fonts/google_fonts.dart';
import 'splash_screen.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

bool timerStarted = false;
bool timerFinished = false;


/// Wraps flutter_local_notifications so the rest of the app can just call
/// NotificationService.scheduleEggDone(...) / cancel() without worrying
/// about platform setup details.
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _eggDoneNotificationId = 1001;

  Future<void> init() async {
    tz_data.initializeTimeZones();
    // Falls back to device-local timezone offset; good enough for an alarm
    // that fires a few minutes from "now".
    tz.setLocalLocation(tz.local);

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(initSettings);

    // Android 13+ needs an explicit runtime notification permission request.
    await Permission.notification.request();
  }

  Future<void> scheduleEggDone(Duration delay, String eggLabel) async {
    await cancel(); // only one egg timer notification at a time

    final scheduledTime = tz.TZDateTime.now(tz.local).add(delay);

    final androidDetails = AndroidNotificationDetails(
      'egg_timer_channel',
      'Egg Timer Alerts',
      channelDescription: 'Alerts you when your egg is done boiling',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      fullScreenIntent: true, // behaves like an alarm, can show over lock screen
      category: AndroidNotificationCategory.alarm,
    );
    final iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
    );
    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.zonedSchedule(
      _eggDoneNotificationId,
      "🥚 Egg's ready!",
      '$eggLabel is done — get it out now!',
      scheduledTime,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
      UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancel() async {
    await _plugin.cancel(_eggDoneNotificationId);
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService().init();
  runApp(const EggTimerApp());
}

const butterYellow = Color(0xFFFFE89A);
const creamWhite = Color(0xFFFFFCF2);
const yolkYellow = Color(0xFFFFC94A);
const warmBrown = Color(0xFF6B5B3E);

class EggTimerApp extends StatelessWidget {
  const EggTimerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'egg-it',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: yolkYellow,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: creamWhite,
        fontFamily: 'Roboto',
      ),
      home: const SplashScreen(),
    );
  }
}
// One preset = a name + total cook time in seconds.
class EggPreset {
  final String name;
  final String description;
  final int seconds;
  final IconData icon;

  const EggPreset({
    required this.name,
    required this.description,
    required this.seconds,
    required this.icon,
  });
}

const List<EggPreset> presets = [
  EggPreset(
    name: '🥚 Soft',
    description: 'Runny yolk',
    seconds: 5 * 60,
    icon: Icons.favorite,
  ),
  EggPreset(
    name: '🍳 Jammy',
    description: 'Creamy center',
    seconds: 8 * 60,
    icon: Icons.egg,
  ),
  EggPreset(
    name: '🌕 Hard',
    description: 'Fully cooked',
    seconds: 12 * 60,
    icon: Icons.circle,
  ),
];
class EggTimerHomePage extends StatefulWidget {
  const EggTimerHomePage({super.key});

  @override
  State<EggTimerHomePage> createState() => _EggTimerHomePageState();
}

class _EggTimerHomePageState extends State<EggTimerHomePage> {
  void _showCelebration() {
  showDialog(
    context: context,
    builder: (_) {
      return AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
        ),
        title: const Text(
          "🥚 Egg Ready!",
          textAlign: TextAlign.center,
        ),
        content: const Text(
          "Enjoy your perfect egg!",
          textAlign: TextAlign.center,
        ),
        actions: [
          Center(
            child: ElevatedButton(
             onPressed: () async {

  await _stopAlarm();

  Navigator.pop(context);
},
              child: const Text("Done"),
            ),
          ),
        ],
      );
    },
  );
}
String get currentPotImage {
  if (_isDone) {
    return 'assets/pot/pot_stage5.png';
  }

  if (!_isRunning && !_isPaused) {
    return 'assets/pot/pot_stage1.png';
  }

  final progress =
      (_totalSeconds - _remainingSeconds) / _totalSeconds;

  if (progress < 0.25) {
    return 'assets/pot/pot_stage1.png';
  }

  if (progress < 0.50) {
    return 'assets/pot/pot_stage2.png';
  }

  if (progress < 0.75) {
    return 'assets/pot/pot_stage3.png';
  }

  return 'assets/pot/pot_stage4.png';
}
bool get showBurner {
  return _isRunning;
}

  int _selectedPresetIndex = 0;
  bool _isCustom = false;
  int _customMinutes = 6;
  int _customSeconds = 0;

  int _totalSeconds = presets[0].seconds;
  int _remainingSeconds = presets[0].seconds;

final AudioPlayer _alarmPlayer = AudioPlayer();

Future<void> _startAlarm() async {
  await _alarmPlayer.setReleaseMode(
    ReleaseMode.loop,
  );

  await _alarmPlayer.play(
    AssetSource('sounds/alarm.mp3'),
  );
}

Future<void> _stopAlarm() async {
  await _alarmPlayer.stop();
}

  Timer? _timer;
  bool _isRunning = false;
  bool _isPaused = false;
  bool _isDone = false;

  int get _effectiveTotalSeconds {
    if (_isCustom) {
      return (_customMinutes * 60) + _customSeconds;
    }
    return presets[_selectedPresetIndex].seconds;
  }
String get cookingMessage {

  if (_isDone) {
    return "Your egg is ready! 🥳";
  }

  if (!_isRunning) {
    return "Ready when you are";
  }

  final progress =
      (_totalSeconds - _remainingSeconds) / _totalSeconds;

  if (progress < .25) {
    return "Getting warm...";
  }

  if (progress < .75) {
    return "Boiling...";
  }

  return "Almost there...";
}
  void _selectPreset(int index) {
    if (_isRunning) return;
    setState(() {
      _selectedPresetIndex = index;
      _isCustom = false;
      _totalSeconds = presets[index].seconds;
      _remainingSeconds = _totalSeconds;
      _isDone = false;
    });
  }

  void _selectCustom() {
    if (_isRunning) return;
    setState(() {
      _isCustom = true;
      _totalSeconds = _effectiveTotalSeconds;
      _remainingSeconds = _totalSeconds;
      _isDone = false;
    });
  }

  void _adjustCustomMinutes(int delta) {
    if (_isRunning) return;
    setState(() {
      _customMinutes = (_customMinutes + delta).clamp(0, 60);
      _totalSeconds = _effectiveTotalSeconds;
      _remainingSeconds = _totalSeconds;
    });
  }

  void _adjustCustomSeconds(int delta) {
    if (_isRunning) return;
    setState(() {
      _customSeconds = (_customSeconds + delta).clamp(0, 59);
      _totalSeconds = _effectiveTotalSeconds;
      _remainingSeconds = _totalSeconds;
    });
  }

void _startTimer() {
  if (_totalSeconds <= 0) return;

  setState(() {
    _isRunning = true;
    _isPaused = false;
    _isDone = false;
  });

  final eggLabel =
      _isCustom ? 'Your egg' : presets[_selectedPresetIndex].name;

  NotificationService().scheduleEggDone(
    Duration(seconds: _remainingSeconds),
    eggLabel,
  );

  _timer?.cancel();

  _timer = Timer.periodic(
    const Duration(seconds: 1),
    (timer) {
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _isRunning = false;
          _isDone = true;

          _startAlarm();

          _timer?.cancel();
          NotificationService().cancel();

          Future.delayed(Duration.zero, () {
            _showCelebration();
          });
        }
      });
    },
  );
} // ← _startTimer ENDS HERE


  void _pauseTimer() {
    setState(() {
      _isRunning = false;
      _isPaused = true;
    });
    _timer?.cancel();
    NotificationService().cancel(); // re-scheduled with new remaining time on resume
  }

 void _resetTimer() {
  _timer?.cancel();

  setState(() {
    _isRunning = false;
    _isPaused = false;
    _isDone = false;

    _totalSeconds = _effectiveTotalSeconds;
    _remainingSeconds = _totalSeconds;
  });
}

  String _formatTime(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    
    return Scaffold(
     
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const SizedBox(height: 8),
              Column(
  children: [


    Text(
      'egg-it',
      style: GoogleFonts.baloo2(
        fontSize: 72,
        fontWeight: FontWeight.w800,
        color: const Color(0xFF4A2C0A),
      ),
    ),
    const SizedBox(height: 4),

    Text(
      'Perfect eggs, every time.',
      style: TextStyle(
        fontSize: 22,
        color: Colors.brown.shade600,
        fontWeight: FontWeight.w500,
      ),
    ),
  ],
),

const SizedBox(height: 18),

              Text(
                'Pick a texture, hit start, get a perfect egg.',
              
                style: TextStyle(color: Colors.grey[700], fontSize:1),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // Preset cards
              Row(
                children: presets.asMap().entries.map((entry) {
                  final index = entry.key;
                  final preset = entry.value;
                  final selected = !_isCustom && _selectedPresetIndex == index;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: _PresetCard(
                        preset: preset,
                        selected: selected,
                        onTap: () => _selectPreset(index),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),

              // Custom option
              GestureDetector(
                onTap: _selectCustom,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  decoration: BoxDecoration(
                    color: _isCustom ? const Color(0xFFE8A23C) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _isCustom ? const Color(0xFFE8A23C) : Colors.grey[300]!,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.tune,
                        color: _isCustom ? Colors.white : Colors.grey[700],
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Custom Time',
                        style: TextStyle(
                          color: _isCustom ? Colors.white : Colors.grey[800],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              if (_isCustom) ...[
                const SizedBox(height: 14),
               Row(
  children: [
    Expanded(
      child: _StepperControl(
        label: 'min',
        value: _customMinutes,
        onIncrement: () => _adjustCustomMinutes(1),
        onDecrement: () => _adjustCustomMinutes(-1),
        enabled: !_isRunning,
      ),
    ),

    const SizedBox(width: 10),

    Expanded(
      child: _StepperControl(
        label: 'sec',
        value: _customSeconds,
        onIncrement: () => _adjustCustomSeconds(5),
        onDecrement: () => _adjustCustomSeconds(-5),
        enabled: !_isRunning,
      ),
    ),
  ],
)
              ],

              const SizedBox(height: 32),

              // Countdown circle
   const SizedBox(height: 32),

Column(
children: [
BoilingPot(
  potImage: currentPotImage,
  isCooking: showBurner,
),


const SizedBox(height: 20),

Text(
  _formatTime(_remainingSeconds),
  style: const TextStyle(
    fontSize: 60,
    fontWeight: FontWeight.bold,
    color: warmBrown,
  ),
),

const SizedBox(height: 8),

Text(
  cookingMessage,
  style: const TextStyle(
    fontSize: 18,
    color: warmBrown,
  ),
),
],
),

const SizedBox(height: 32),

              const SizedBox(height: 32),

              // Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!_isRunning)
                    ElevatedButton.icon(
                      onPressed: _totalSeconds > 0 ? _startTimer : null,
                      icon: const Icon(Icons.play_arrow),
                     label: Text(
  _isPaused
      ? 'Resume Cooking'
      : '🍳 Start Cooking',
),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE8A23C),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: _pauseTimer,
                      icon: const Icon(Icons.pause),
                      label: const Text('Pause'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[700],
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _resetTimer,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reset'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),

const SizedBox(height: 20),

Row(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [

    TextButton.icon(
      icon: const Icon(Icons.settings_outlined),
      label: const Text('Settings'),
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const SettingsPage(),
          ),
        );
      },
    ),

    const SizedBox(width: 20),

    TextButton.icon(
      icon: const Icon(Icons.info_outline),
      label: const Text('About'),
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const AboutPage(),
          ),
        );
      },
    ),
  ],
),

const SizedBox(height: 8),

const Text(
  'Version 1.0.0',
  style: TextStyle(
    color: Colors.grey,
    fontSize: 12,
  ),
),

              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

class _PresetCard extends StatelessWidget {
  final EggPreset preset;
  final bool selected;
  final VoidCallback onTap;

  const _PresetCard({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final minutes = preset.seconds ~/ 60;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? yolkYellow : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? yolkYellow : Colors.grey[300]!,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: yolkYellow.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Column(
          children: [
            Icon(
              preset.icon,
              color: selected ? Colors.white : yolkYellow,
              size: 26,
            ),
            const SizedBox(height: 6),
            Text(
              preset.name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : Colors.grey[800],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$minutes min',
              style: TextStyle(
                fontSize: 11,
                color: selected ? Colors.white.withValues(alpha: 0.9) : Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperControl extends StatelessWidget {
  final String label;
  final int value;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final bool enabled;

  const _StepperControl({
    required this.label,
    required this.value,
    required this.onIncrement,
    required this.onDecrement,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: enabled ? onDecrement : null,
            icon: const Icon(Icons.remove_circle_outline),
            iconSize: 18,
          ),
          SizedBox(
            width:45,
            child: Text(
              '$value $label',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          IconButton(
            onPressed: enabled ? onIncrement : null,
            icon: const Icon(Icons.add_circle_outline),
            iconSize: 18,
          ),
        ],
      ),
    );
  }
}