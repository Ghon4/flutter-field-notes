import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'screen.dart';

/// The demo app. The locale is Arabic on purpose: the layout has to mirror
/// because the app says it is Arabic, not because a widget was told to.
void main() {
  runApp(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const A11yScreen(),
    ),
  );
}
