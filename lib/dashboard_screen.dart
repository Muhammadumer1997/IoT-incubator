import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'main.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _updatingRelay = false;
  bool _updatingTrayTimer = false;
  bool _updatingTempThreshold = false;
  bool _updatingHumidityThreshold = false;

  Future<void> _refresh() async {
    await ref.read(incubatorServiceProvider).fetchOnce();
  }

  String _formatTimestamp(int value) {
    if (value <= 0) return 'N/A';

    try {
      return DateFormat('dd MMM yyyy, hh:mm a')
          .format(DateTime.fromMillisecondsSinceEpoch(value));
    } catch (_) {
      return 'N/A';
    }
  }

  Future<void> _toggleRelay(bool value) async {
    setState(() => _updatingRelay = true);

    try {
      await ref.read(incubatorServiceProvider).updateRelay(value);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Relay update failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _updatingRelay = false);
    }
  }

  Future<void> _toggleTrayTimer(bool value) async {
    setState(() => _updatingTrayTimer = true);

    try {
      await ref.read(incubatorServiceProvider).updateTrayTimer(value);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tray timer update failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _updatingTrayTimer = false);
    }
  }

  Future<void> _updateTempThreshold(double value) async {
    setState(() => _updatingTempThreshold = true);

    try {
      await ref.read(incubatorServiceProvider).updateTemperatureThreshold(value);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Temperature threshold update failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _updatingTempThreshold = false);
    }
  }

  Future<void> _updateHumidityThreshold(double value) async {
    setState(() => _updatingHumidityThreshold = true);

    try {
      await ref.read(incubatorServiceProvider).updateHumidityThreshold(value);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Humidity threshold update failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _updatingHumidityThreshold = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final incubatorAsync = ref.watch(incubatorStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Egg Incubator',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Profile / Settings',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
            icon: const Icon(Icons.settings_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: incubatorAsync.when(
          loading: () => const _DashboardLoadingView(),
          error: (error, stack) => _DashboardErrorView(
            onRetry: _refresh,
            message: 'Unable to load incubator data.\n$error',
          ),
          data: (data) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              children: [
                _HeaderBanner(deviceOnline: data.deviceOnline),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        title: 'Temperature',
                        value: '${data.temperature.toStringAsFixed(1)} °C',
                        icon: Icons.thermostat_rounded,
                        subtitle: 'Live sensor reading',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _MetricCard(
                        title: 'Humidity',
                        value: '${data.humidity.toStringAsFixed(1)} %',
                        icon: Icons.water_drop_rounded,
                        subtitle: 'Realtime environment',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: _StatusCard(
                        title: 'Relay Status',
                        value: data.relayOn ? 'ON' : 'OFF',
                        icon: data.relayOn
                            ? Icons.power_settings_new_rounded
                            : Icons.power_off_rounded,
                        active: data.relayOn,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _StatusCard(
                        title: 'Tray Timer',
                        value: data.trayTimerEnabled ? 'Enabled' : 'Disabled',
                        icon: Icons.sync_rounded,
                        active: data.trayTimerEnabled,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: _StatusCard(
                        title: 'Temp Relay',
                        value: data.tempRelayOn ? 'ON' : 'OFF',
                        icon: Icons.thermostat_auto_rounded,
                        active: data.tempRelayOn,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _StatusCard(
                        title: 'Humidity Relay',
                        value: data.humidityRelayOn ? 'ON' : 'OFF',
                        icon: Icons.water_rounded,
                        active: data.humidityRelayOn,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),
                _SectionTitle(
                  title: 'Control Panel',
                  subtitle: 'Changes apply instantly when toggled',
                ),
                const SizedBox(height: 12),

                _GlassCard(
                  child: Column(
                    children: [
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Relay ON / OFF',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          _updatingRelay
                              ? 'Updating...'
                              : 'Control relay instantly',
                        ),
                        value: data.relayOn,
                        onChanged: _updatingRelay ? null : _toggleRelay,
                      ),
                      const Divider(height: 24, color: Colors.white10),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Tray Timer Enable / Disable',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          _updatingTrayTimer
                              ? 'Updating...'
                              : 'Control tray timer instantly',
                        ),
                        value: data.trayTimerEnabled,
                        onChanged:
                        _updatingTrayTimer ? null : _toggleTrayTimer,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                _SectionTitle(
                  title: 'Threshold Settings',
                  subtitle: 'Set temperature and humidity limits',
                ),
                const SizedBox(height: 12),

                _GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.thermostat_rounded,
                              color: Color(0xFF2BD4A7)),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Temperature Threshold',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            '${data.temperatureThreshold.toStringAsFixed(1)} °C',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2BD4A7),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Slider(
                        value: data.temperatureThreshold.clamp(20.0, 50.0),
                        min: 20,
                        max: 50,
                        divisions: 60,
                        label: data.temperatureThreshold.toStringAsFixed(1),
                        onChanged: _updatingTempThreshold
                            ? null
                            : (value) =>
                            _updateTempThreshold(double.parse(
                              value.toStringAsFixed(1),
                            )),
                      ),
                      if (_updatingTempThreshold)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text(
                            'Updating temperature threshold...',
                            style: TextStyle(color: Colors.white70),
                          ),
                        ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          const Icon(Icons.water_drop_rounded,
                              color: Color(0xFF2BD4A7)),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Humidity Threshold',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Text(
                            '${data.humidityThreshold.toStringAsFixed(1)} %',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2BD4A7),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Slider(
                        value: data.humidityThreshold.clamp(20.0, 100.0),
                        min: 20,
                        max: 100,
                        divisions: 80,
                        label: data.humidityThreshold.toStringAsFixed(1),
                        onChanged: _updatingHumidityThreshold
                            ? null
                            : (value) =>
                            _updateHumidityThreshold(double.parse(
                              value.toStringAsFixed(1),
                            )),
                      ),
                      if (_updatingHumidityThreshold)
                        const Text(
                          'Updating humidity threshold...',
                          style: TextStyle(color: Colors.white70),
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),
                _SectionTitle(
                  title: 'Device Activity',
                  subtitle: 'Current status and last activity information',
                ),
                const SizedBox(height: 12),

                _GlassCard(
                  child: Column(
                    children: [
                      _InfoTile(
                        icon: Icons.cloud_done_rounded,
                        label: 'Device Status',
                        value: data.deviceOnline ? 'Online' : 'Offline',
                        valueColor: data.deviceOnline
                            ? const Color(0xFF2BD4A7)
                            : Colors.redAccent,
                      ),
                      _InfoTile(
                        icon: Icons.update_rounded,
                        label: 'Last Updated',
                        value: _formatTimestamp(data.updatedAt),
                      ),
                      _InfoTile(
                        icon: Icons.rotate_right_rounded,
                        label: 'Last Tray Movement',
                        value: _formatTimestamp(data.lastTrayMoveAt),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// =====================
/// SETTINGS / PROFILE
/// =====================
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _GlassCard(
            child: Row(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF14B88A), Color(0xFF2BD4A7)],
                    ),
                  ),
                  child: const Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Logged In User',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white60,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user?.email ?? 'No email found',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _GlassCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
              title: const Text(
                'Logout',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Sign out from this device'),
              onTap: () async {
                await ref.read(authServiceProvider).logout();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                      (_) => false,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// =====================
/// WIDGETS
/// =====================
class _HeaderBanner extends StatefulWidget {
  final bool deviceOnline;

  const _HeaderBanner({required this.deviceOnline});

  @override
  State<_HeaderBanner> createState() => _HeaderBannerState();
}

class _HeaderBannerState extends State<_HeaderBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
      lowerBound: 0.8,
      upperBound: 1.15,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final online = widget.deviceOnline;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF0C211B), Color(0xFF14332A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [Color(0xFF14B88A), Color(0xFF2BD4A7)],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF14B88A).withOpacity(0.24),
                  blurRadius: 18,
                ),
              ],
            ),
            child: const Icon(
              Icons.egg_alt_rounded,
              size: 32,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Incubator Overview',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Live monitoring with Firebase Realtime Database',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.68),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ScaleTransition(
                      scale: _pulse,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: online
                              ? const Color(0xFF2BD4A7)
                              : Colors.redAccent,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: (online
                                  ? const Color(0xFF2BD4A7)
                                  : Colors.redAccent)
                                  .withOpacity(0.45),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      online ? 'Device Online' : 'Device Offline',
                      style: TextStyle(
                        color: online
                            ? const Color(0xFF2BD4A7)
                            : Colors.redAccent,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: const Color(0xFF14B88A).withOpacity(0.12),
            ),
            child: Icon(icon, color: const Color(0xFF2BD4A7)),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              color: Colors.white.withOpacity(0.72),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: Text(
              value,
              key: ValueKey(value),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 12.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final bool active;

  const _StatusCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: active
                  ? const Color(0xFF14B88A).withOpacity(0.15)
                  : Colors.white.withOpacity(0.05),
            ),
            child: Icon(
              icon,
              color: active ? const Color(0xFF2BD4A7) : Colors.white70,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.68),
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: active ? const Color(0xFF2BD4A7) : Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(color: Colors.white.withOpacity(0.62)),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF2BD4A7), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.72),
                fontSize: 14,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: valueColor ?? Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;

  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _DashboardLoadingView extends StatelessWidget {
  const _DashboardLoadingView();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(18),
      children: List.generate(
        6,
            (index) => Container(
          margin: const EdgeInsets.only(bottom: 14),
          height: index == 0 ? 100 : 120,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
    );
  }
}

class _DashboardErrorView extends StatelessWidget {
  final Future<void> Function() onRetry;
  final String message;

  const _DashboardErrorView({
    required this.onRetry,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(22),
      children: [
        const SizedBox(height: 90),
        Icon(
          Icons.cloud_off_rounded,
          size: 78,
          color: Colors.white.withOpacity(0.65),
        ),
        const SizedBox(height: 18),
        const Center(
          child: Text(
            'Unable to load data',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withOpacity(0.68),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: onRetry,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF14B88A),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text('Retry'),
        ),
      ],
    );
  }
}