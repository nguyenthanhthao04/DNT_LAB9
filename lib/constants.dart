import 'package:flutter/material.dart';

const Color kPrimary = Color(0xFF2196F3);
const Color kTextDark = Color(0xFF263238);
const Color kTextMuted = Color(0xFF78909C);
const Color kWeatherPanel = Color(0xFFEAF3FD);

const LinearGradient kBackgroundGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFFEDE7F6), Color(0xFFE3F2FD)],
);

const TextStyle kTitleStyle = TextStyle(
  fontSize: 26,
  fontWeight: FontWeight.bold,
  color: kTextDark,
);

const TextStyle kPlaceStyle = TextStyle(
  fontSize: 22,
  fontWeight: FontWeight.bold,
  color: kTextDark,
);

const TextStyle kMutedStyle = TextStyle(fontSize: 13, color: kTextMuted);

const TextStyle kDescriptionStyle = TextStyle(
  fontSize: 18,
  fontWeight: FontWeight.w600,
  color: kTextDark,
);

const TextStyle kTempStyle = TextStyle(
  fontSize: 64,
  fontWeight: FontWeight.bold,
  color: kTextDark,
);

const TextStyle kTileLabelStyle = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w600,
  color: kTextDark,
);

const TextStyle kTileValueStyle = TextStyle(fontSize: 13, color: kTextMuted);

const TextStyle kErrorStyle = TextStyle(fontSize: 16, color: Color(0xFFD32F2F));
