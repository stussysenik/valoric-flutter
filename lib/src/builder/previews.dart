// Widget previews — interactive previews for the composition engine output.
//
// These @Preview annotations let you see the design system variants in the
// Flutter Widget Previewer (IDE sidebar or `flutter widget-preview start`).
// Each variant renders the same IR with a different DesignSystem config.

import 'package:flutter/material.dart';
import 'package:flutter/widget_previews.dart';

import '../ai/composition_engine.dart';
import '../emit/emit.dart';
import '../ir/ir.dart';
import '../scale/style.dart';
import 'app_theme.dart';
import 'showcase_screen.dart';

/// The reading list IR — built once, rendered with different design systems.
App get _readingList => DesignKnowledge().composeReadingList(items: const [
      ReadingItem(
        key: 'b1',
        title: 'Design as Art',
        author: 'Bruno Munari',
        tag: 'Design',
        coverUrl: 'https://images.unsplash.com/photo-1544947950-fa07a98d237f?w=400',
      ),
      ReadingItem(
        key: 'b2',
        title: 'The Design of Everyday Things',
        author: 'Don Norman',
        tag: 'UX',
        coverUrl: 'https://images.unsplash.com/photo-1589829085413-56de8ae18c73?w=400',
      ),
      ReadingItem(
        key: 'b3',
        title: 'Grid Systems',
        author: 'Josef Müller-Brockmann',
        tag: 'Layout',
        coverUrl: 'https://images.unsplash.com/photo-1543002588-bfa74002ed7e?w=400',
      ),
      ReadingItem(
        key: 'b4',
        title: 'Thinking with Type',
        author: 'Ellen Lupton',
        tag: 'Typography',
        coverUrl: 'https://images.unsplash.com/photo-1524578271613-d550eacf6090?w=400',
      ),
      ReadingItem(
        key: 'b5',
        title: 'Sprint',
        author: 'Jake Knapp',
        tag: 'Process',
        coverUrl: 'https://images.unsplash.com/photo-1532012197267-da84d127e765?w=400',
      ),
      ReadingItem(
        key: 'b6',
        title: 'Atomic Design',
        author: 'Brad Frost',
        tag: 'Systems',
        coverUrl: 'https://images.unsplash.com/photo-1512820790803-83ca734da794?w=400',
      ),
    ]);

/// Renders the reading list with the Scandinavian design system.
@Preview(name: 'Reading List — Scandinavian', group: 'Design Variants')
Widget readingListScandinavian() {
  return _previewWith(DesignSystem.scandinavian, Brightness.light);
}

/// Renders the reading list with the dark mode design system.
@Preview(name: 'Reading List — Dark Mode', group: 'Design Variants')
Widget readingListDark() {
  return _previewWith(DesignSystem.darkMode, Brightness.dark);
}

/// Renders the reading list with the warm editorial design system.
@Preview(name: 'Reading List — Warm Editorial', group: 'Design Variants')
Widget readingListWarm() {
  return _previewWith(DesignSystem.warmEditorial, Brightness.light);
}

Widget _previewWith(DesignSystem system, Brightness brightness) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      body: EmitterDesignScope(
        designSystem: system,
        child: ValoricApp(
          app: _readingList,
          brightness: brightness,
        ),
      ),
    ),
  );
}

/// Full showcase screen with variant selector.
@Preview(name: 'Showcase Screen', group: 'Screens', size: Size(1200, 800))
Widget showcaseScreen() {
  return const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: ShowcaseScreen(),
  );
}
