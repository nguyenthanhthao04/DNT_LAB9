import 'package:flutter/material.dart';

import '../constants.dart';

class WeatherIcon extends StatelessWidget {
  const WeatherIcon({super.key, required this.conditionId, this.size = 90});

  final int conditionId;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (conditionId == 801 || conditionId == 802) {
      return SizedBox(
        width: size * 1.2,
        height: size,
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              child: Icon(Icons.wb_sunny, size: size * 0.7, color: kPrimary),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Icon(Icons.cloud, size: size * 0.8, color: kPrimary),
            ),
          ],
        ),
      );
    }

    if (conditionId >= 500 && conditionId < 600) {
      final drop = Icon(Icons.water_drop, size: size * 0.24, color: kPrimary);
      return SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Icon(Icons.cloud, size: size * 0.8, color: kPrimary),
            Positioned(
              bottom: 0,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  drop,
                  SizedBox(width: size * 0.06),
                  drop,
                  SizedBox(width: size * 0.06),
                  drop,
                ],
              ),
            ),
          ],
        ),
      );
    }

    final IconData icon;
    final Color color;
    if (conditionId < 300) {
      icon = Icons.thunderstorm;
      color = kPrimary;
    } else if (conditionId < 400) {
      icon = Icons.grain;
      color = kPrimary;
    } else if (conditionId < 700) {
      icon = Icons.ac_unit;
      color = kPrimary;
    } else if (conditionId < 800) {
      icon = Icons.foggy;
      color = kPrimary;
    } else if (conditionId == 800) {
      icon = Icons.wb_sunny;
      color = const Color(0xFFFFA000);
    } else {
      icon = Icons.cloud;
      color = kPrimary;
    }
    return Icon(icon, size: size, color: color);
  }
}
