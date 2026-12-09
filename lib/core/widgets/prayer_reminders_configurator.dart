import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';
import '../theme/app_palette.dart';

/// Reusable, opt-in Personalized Prayer Schedule Configurator:
/// - Used in First-Launch Onboarding Walkthrough, AuthView Setup, Agpeya Alarms, and Profile Settings!
/// - Lets the user opt-in to personalized name reminders («يلا بينا نصلي يا [اسمك] — صلاة [الساعة] ☦️»),
///   opt-in to spoken voice greeting on open, toggle any Agpeya hours, and pick custom times for each hour.
class PrayerRemindersConfigurator extends StatefulWidget {
  final String? previewUserName;
  final bool compact;
  final VoidCallback? onChanged;

  const PrayerRemindersConfigurator({
    super.key,
    this.previewUserName,
    this.compact = false,
    this.onChanged,
  });

  @override
  State<PrayerRemindersConfigurator> createState() =>
      _PrayerRemindersConfiguratorState();
}

class _PrayerRemindersConfiguratorState
    extends State<PrayerRemindersConfigurator> {
  final StorageService _storage = StorageService();
  final Set<String> _enabledHours = {};
  Map<String, ({int hour, int minute})> _customTimes = {};
  bool _optInPersonalName = false;
  bool _optInVoiceGreeting = false;
  bool _loaded = false;

  static const List<String> _orderedHourIds = [
    'prime',
    'terce',
    'sext',
    'none',
    'vespers',
    'compline',
    'midnight',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _storage.init();
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(NotificationService.agpeyaAlarmsPrefsKey) ?? [];
    if (!mounted) return;
    setState(() {
      _enabledHours
        ..clear()
        ..addAll(saved);
      _customTimes = _storage.getCustomAgpeyaTimes();
      _optInPersonalName = _storage.isPersonalizedPrayerAlarmOptIn();
      _optInVoiceGreeting = _storage.isPrayerVoiceGreetingEnabled();
      _loaded = true;
    });
  }

  String get _effectiveName {
    final override = (widget.previewUserName ?? '').trim();
    if (override.isNotEmpty) return override;
    return _storage.getUserName();
  }

  String _formatTimeAr(int hour, int minute) {
    final isPm = hour >= 12;
    final h12 = hour % 12 == 0 ? 12 : hour % 12;
    final mStr = minute.toString().padLeft(2, '0');
    const en = '0123456789';
    const ar = '٠١٢٣٤٥٦٧٨٩';
    var raw = '$h12:$mStr ${isPm ? "م" : "ص"}';
    for (int i = 0; i < en.length; i++) {
      raw = raw.replaceAll(en[i], ar[i]);
    }
    return raw;
  }

  Future<void> _persistAndSync({bool requestPerm = false}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      NotificationService.agpeyaAlarmsPrefsKey,
      _enabledHours.toList(),
    );
    await _storage.setPersonalizedPrayerAlarmOptIn(_optInPersonalName);
    await _storage.setPrayerVoiceGreetingEnabled(_optInVoiceGreeting);
    if (requestPerm && _enabledHours.isNotEmpty) {
      await NotificationService().requestPermission();
    }
    await NotificationService().syncAgpeyaAlarms(_enabledHours);
    widget.onChanged?.call();
  }

  Future<void> _pickTimeForHour(String hourId) async {
    final slot = NotificationService.agpeyaAlarmCatalog[hourId]!;
    final current = _customTimes[hourId];
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: current?.hour ?? slot.hour,
        minute: current?.minute ?? slot.minute,
      ),
      helpText: 'اختار ميعاد صلاة ${slot.hourNameAr}',
      confirmText: 'حفظ الميعاد',
      cancelText: 'إلغاء',
    );
    if (picked == null || !mounted) return;
    HapticFeedback.selectionClick();
    await _storage.setCustomAgpeyaTime(hourId, picked.hour, picked.minute);
    setState(() {
      _customTimes[hourId] = (hour: picked.hour, minute: picked.minute);
      _enabledHours.add(hourId);
    });
    await _persistAndSync(requestPerm: true);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (!_loaded) {
      return const Padding(
        padding: EdgeInsets.all(20),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    final previewHour = _enabledHours.isNotEmpty ? _enabledHours.first : 'prime';
    final previewCopy = NotificationService.buildPersonalizedPrayerCopy(
      hourId: previewHour,
      userName: _effectiveName,
      optInName: _optInPersonalName,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Live Notification Preview Card showing how the alert will look!
        Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: p.goldSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.goldBorder),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.asset(
                  'assets/images/app_launcher_icon.png',
                  width: 38,
                  height: 38,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'معاينة شكل التذكير وقت الصلاة:',
                      style: GoogleFonts.cairo(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: p.accent,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      previewCopy.title,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      previewCopy.body.split('\n').first,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 11,
                        color: p.inkSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // Explicit Opt-in Consent Toggle for Personalized Name Greeting
        Container(
          decoration: BoxDecoration(
            color: p.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _optInPersonalName ? p.accent : p.border),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              children: [
              SwitchListTile(
                dense: true,
                activeThumbColor: p.accent,
                secondary: Icon(Icons.notifications_active_rounded,
                    color: _optInPersonalName ? p.accent : p.inkMuted, size: 21),
                title: Text(
                  'نادي عليّا باسمي وقت الصلاة',
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: p.ink,
                  ),
                ),
                subtitle: Text(
                  'موافقة اختيارية: الموبايل يقولك «يلا بينا نصلي يا اسمك» حسب وقت الصلاة',
                  style: GoogleFonts.cairo(fontSize: 11, color: p.inkSecondary),
                ),
                value: _optInPersonalName,
                onChanged: (val) async {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _optInPersonalName = val;
                    if (val && _enabledHours.isEmpty) {
                      // Pre-select gentle default morning + evening hours when opting in!
                      _enabledHours.addAll(['prime', 'compline']);
                    }
                  });
                  await _persistAndSync(requestPerm: val);
                },
              ),
              Divider(color: p.border, height: 1),
              SwitchListTile(
                dense: true,
                activeThumbColor: p.accent,
                secondary: Icon(Icons.record_voice_over_rounded,
                    color: _optInVoiceGreeting ? p.accent : p.inkMuted, size: 20),
                title: Text(
                  'تذكير صوتي مصري دافئ (والموبايل مقفول) 🎙️',
                  style: GoogleFonts.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
                subtitle: Text(
                  'صوت راجل مصري دافئ يفكّرك بوقت كل صلاة تلقائياً والموبايل مقفول (ولو قفلته يرجع لنغمة موبايلك العادية)',
                  style: GoogleFonts.cairo(fontSize: 10.5, color: p.inkMuted),
                ),
                value: _optInVoiceGreeting,
                onChanged: (val) async {
                  HapticFeedback.selectionClick();
                  setState(() => _optInVoiceGreeting = val);
                  await _persistAndSync();
                },
              ),
            ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Custom Time Picker List for Each Prayer Hour
        Text(
          'اختار الصلوات والميعاد اللي يناسب يومك (اضغط على الساعة لتعديل الميعاد):',
          style: GoogleFonts.cairo(
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: p.inkSecondary,
          ),
        ),
        const SizedBox(height: 8),

        Container(
          decoration: BoxDecoration(
            color: p.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border),
          ),
          child: Column(
            children: List.generate(_orderedHourIds.length, (i) {
              final hourId = _orderedHourIds[i];
              final slot = NotificationService.agpeyaAlarmCatalog[hourId]!;
              final isOn = _enabledHours.contains(hourId);
              final custom = _customTimes[hourId];
              final h = custom?.hour ?? slot.hour;
              final m = custom?.minute ?? slot.minute;

              return Column(
                children: [
                  if (i > 0) Divider(color: p.border, height: 1),
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: widget.compact ? 4 : 6,
                    ),
                    child: Row(
                      children: [
                        Checkbox(
                          value: isOn,
                          activeColor: p.accent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5),
                          ),
                          onChanged: (val) async {
                            HapticFeedback.selectionClick();
                            setState(() {
                              if (val == true) {
                                _enabledHours.add(hourId);
                              } else {
                                _enabledHours.remove(hourId);
                              }
                            });
                            await _persistAndSync(requestPerm: val == true);
                          },
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => _pickTimeForHour(hourId),
                            child: Text(
                              'صلاة ${slot.hourNameAr}',
                              style: GoogleFonts.cairo(
                                fontSize: 13,
                                fontWeight: isOn ? FontWeight.bold : FontWeight.w500,
                                color: isOn ? p.ink : p.inkSecondary,
                              ),
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _pickTimeForHour(hourId),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isOn ? p.goldSoft : p.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isOn ? p.goldBorder : p.border,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 13.5,
                                  color: isOn ? p.accent : p.inkMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _formatTimeAr(h, m),
                                  style: GoogleFonts.cairo(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: isOn ? p.accent : p.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
          ),
        ),

        const SizedBox(height: 10),

        // Instant Preview Test Button
        OutlinedButton.icon(
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            HapticFeedback.mediumImpact();
            await NotificationService().requestPermission();
            await NotificationService().sendTestPrayerReminderNow(
              hourId: previewHour,
              overrideName: _effectiveName,
              overrideOptInName: _optInPersonalName,
              speakNow: _optInVoiceGreeting,
            );
            if (!mounted) return;
            messenger.showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                content: Text(
                  'بعتنالك تجربة التذكير باللوجو واسمك فوق في شريط الإشعارات ☦️',
                  style: GoogleFonts.cairo(fontSize: 12),
                ),
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: p.accent,
            side: BorderSide(color: p.goldBorder),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 10),
          ),
          icon: const Icon(Icons.notifications_outlined, size: 17),
          label: Text(
            'جرّب التذكير دلوقتي باللوجو واسمك',
            style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
