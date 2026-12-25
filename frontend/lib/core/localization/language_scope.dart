/// ORCA Financing - Language Scope Widget
///
/// An [InheritedNotifier] that exposes [appLanguage] to the widget tree.
/// Widgets call [watchAppLanguage] to rebuild when the language changes.
library orca_frontend.core.localization.language_scope;

import 'package:flutter/material.dart';
import 'language_notifier.dart';

/// Provides [appLanguage] to descendant widgets.
class AppLanguageScope extends InheritedNotifier<ValueNotifier<String>> {
  const AppLanguageScope({
    super.key,
    required ValueNotifier<String> language,
    required super.child,
  }) : super(notifier: language);
}

/// Registers a dependency on [AppLanguageScope] so the calling widget
/// rebuilds when the language changes.
void watchAppLanguage(BuildContext context) {
  context.dependOnInheritedWidgetOfExactType<AppLanguageScope>();
}
