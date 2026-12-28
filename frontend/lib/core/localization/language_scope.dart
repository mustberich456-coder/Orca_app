/// ORCA Financing - Language Scope Widget
///
/// An [InheritedNotifier] that exposes [appLanguage] to the widget tree.
/// Widgets call [watchAppLanguage] to rebuild when the language changes.
library orca_frontend.core.localization.language_scope;

import 'package:material_ui/material_ui.dart';
import 'language_notifier.dart';
import 'package:orca_frontend/core/theme/theme_notifier.dart';

/// Notifies app screens when the active language or theme changes.
class AppLanguageScope extends InheritedNotifier<Listenable> {
  AppLanguageScope({
    super.key,
    required super.child,
  }) : super(notifier: Listenable.merge([appLanguage, appThemeMode]));
}

/// Registers a dependency on [AppLanguageScope] so the calling widget
/// rebuilds when a user preference changes.
void watchAppLanguage(BuildContext context) {
  context.dependOnInheritedWidgetOfExactType<AppLanguageScope>();
}
