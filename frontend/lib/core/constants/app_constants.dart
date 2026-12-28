/// ORCA Financing - Application Constants
///
/// Centralized color palette and static constants.
library orca_frontend.core.constants;

import 'package:material_ui/material_ui.dart';
import 'package:orca_frontend/core/theme/theme_notifier.dart';

// ─── Dark Background Layers ───────────────────────────────────────────────────

/// Deepest background – near-black with a blue undertone (like the design refs).
Color get orcaBlack => appThemeMode.value == ThemeMode.dark
    ? const Color(0xFF0D0F14)
    : kLightBackground;

/// Secondary background used for sheets, bottom bars.
Color get orcaSurface => appThemeMode.value == ThemeMode.dark
    ? const Color(0xFF141720)
    : Colors.white;

/// Card / elevated surface color.
Color get orcaCard => appThemeMode.value == ThemeMode.dark
    ? const Color(0xFF1C2030)
    : Colors.white;

/// Slightly lighter card – used for inner containers.
Color get orcaCardAlt => appThemeMode.value == ThemeMode.dark
    ? const Color(0xFF232840)
    : kLightInputFill;

// ─── Brand Colors ─────────────────────────────────────────────────────────────

/// Primary brand coral-red (matches the accent in the banking app designs).
const Color orcaRed = Color(0xFFFF5A5A);

/// Gradient start for the hero balance card (warm coral).
const Color orcaGradStart = Color(0xFFFF5A5A);

/// Gradient end for the hero balance card (deep salmon).
const Color orcaGradEnd = Color(0xFFFF8C42);

/// Secondary accent: soft teal highlight used sparingly.
const Color orcaTeal = Color(0xFF4ECDC4);

// ─── Text ─────────────────────────────────────────────────────────────────────

/// Primary text on dark backgrounds.
Color get orcaText => appThemeMode.value == ThemeMode.dark
    ? const Color(0xFFF0F2F7)
    : kLightOnSurface;

/// Muted / secondary text.
Color get orcaMuted => appThemeMode.value == ThemeMode.dark
    ? const Color(0xFF7B8599)
    : const Color(0xFF606A7E);

/// Slightly lighter muted – used on cards.
Color get orcaMutedLight => appThemeMode.value == ThemeMode.dark
    ? const Color(0xFFA3AABB)
    : const Color(0xFF485264);

// ─── Borders & Dividers ───────────────────────────────────────────────────────

/// Dark-mode border.
Color get kDarkBorder => appThemeMode.value == ThemeMode.dark
    ? const Color(0xFF252D3D)
    : kLightBorder;

/// Divider color in lists.
Color get kDividerColor => kDarkBorder;

// ─── Light Mode (kept for compatibility, app defaults to dark) ────────────────

const Color kLightBackground = Color(0xFFF4F6FB);
const Color kLightInputFill = Color(0xFFEDF0F7);
const Color kLightBorder = Color(0xFFD6DCE8);
const Color kLightOnSurface = Color(0xFF131722);
