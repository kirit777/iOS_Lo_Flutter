import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/ios_theme.dart';
import '../../providers/apps_provider.dart';

class IosWeatherApp extends StatefulWidget {
  const IosWeatherApp({super.key});

  @override
  State<IosWeatherApp> createState() => _IosWeatherAppState();
}

class _IosWeatherAppState extends State<IosWeatherApp> {
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _refresh(requestPerm: true);
  }

  Future<void> _refresh({bool requestPerm = false}) async {
    setState(() => _refreshing = true);
    await context
        .read<AppsProvider>()
        .refreshWeather(requestPermission: requestPerm);
    if (mounted) setState(() => _refreshing = false);
  }

  IconData _codeIcon(int code) {
    if (code == 0) return CupertinoIcons.sun_max_fill;
    if (code == 1 || code == 2) return CupertinoIcons.cloud_sun_fill;
    if (code == 3) return CupertinoIcons.cloud_fill;
    if (code >= 51 && code <= 82) return CupertinoIcons.cloud_rain_fill;
    if (code >= 95) return CupertinoIcons.cloud_bolt_rain_fill;
    return CupertinoIcons.cloud_sun_fill;
  }

  Color _codeColor(int code) {
    if (code == 0 || code == 1 || code == 2) return const Color(0xFFFFD60A);
    if (code >= 51 && code <= 82) return const Color(0xFF64D2FF);
    return Colors.white;
  }

  @override
  Widget build(BuildContext context) {
    final weather = context.watch<AppsProvider>().weather;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF101B2E),
              Color(0xFF1E3252),
              Color(0xFF0E1726),
            ],
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () => _refresh(requestPerm: true),
            child: ListView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: const Icon(
                        CupertinoIcons.chevron_back,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => _refresh(requestPerm: true),
                      child: _refreshing
                          ? const CupertinoActivityIndicator(
                              color: Colors.white,
                            )
                          : const Icon(
                              CupertinoIcons.location_fill,
                              color: Colors.white,
                              size: 20,
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Center(
                  child: Column(
                    children: [
                      Text(
                        weather?.city ?? 'Locating...',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.4,
                        ),
                      ),
                      Text(
                        weather != null ? '${weather.currentTemp}°' : '--°',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 84,
                          fontWeight: FontWeight.w200,
                          height: 1.05,
                          letterSpacing: -2.0,
                        ),
                      ),
                      Text(
                        weather?.condition ?? 'Fetching live forecast',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        weather != null
                            ? 'H:${weather.highTemp}°   L:${weather.lowTemp}°'
                            : 'Open-Meteo Live',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Hourly Forecast Glass Card
                if (weather != null && weather.hourly.isNotEmpty) ...[
                  IosGlassContainer(
                    borderRadius: 22,
                    blur: 22,
                    color: Colors.white.withValues(alpha: 0.10),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${weather.condition} conditions with wind near ${weather.windKmh.round()} km/h.',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13.5,
                          ),
                        ),
                        Divider(
                          height: 22,
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                        SizedBox(
                          height: 86,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: weather.hourly.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 22),
                            itemBuilder: (ctx, idx) {
                              final h = weather.hourly[idx];
                              return Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    h.hourLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Icon(
                                    _codeIcon(h.code),
                                    color: _codeColor(h.code),
                                    size: 22,
                                  ),
                                  Text(
                                    '${h.temp}°',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // 7-Day Forecast Card
                if (weather != null && weather.daily.isNotEmpty) ...[
                  IosGlassContainer(
                    borderRadius: 22,
                    blur: 22,
                    color: Colors.white.withValues(alpha: 0.10),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              CupertinoIcons.calendar,
                              size: 14,
                              color: Colors.white.withValues(alpha: 0.65),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '7-DAY FORECAST',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...weather.daily.map((d) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 58,
                                  child: Text(
                                    d.dayLabel,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Icon(
                                  _codeIcon(d.code),
                                  color: _codeColor(d.code),
                                  size: 20,
                                ),
                                const SizedBox(width: 18),
                                SizedBox(
                                  width: 34,
                                  child: Text(
                                    '${d.minTemp}°',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.65),
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Container(
                                    height: 5,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(4),
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFF5AC8FA),
                                          Color(0xFFFFD60A),
                                          Color(0xFFFF9500),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 34,
                                  child: Text(
                                    '${d.maxTemp}°',
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _WeatherMetricCard(
                          icon: CupertinoIcons.drop_fill,
                          title: 'HUMIDITY',
                          value: '${weather.humidity}%',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _WeatherMetricCard(
                          icon: CupertinoIcons.wind,
                          title: 'WIND',
                          value: '${weather.windKmh.round()} km/h',
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WeatherMetricCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _WeatherMetricCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return IosGlassContainer(
      borderRadius: 20,
      blur: 20,
      color: Colors.white.withValues(alpha: 0.10),
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white70, size: 14),
              const SizedBox(width: 5),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
