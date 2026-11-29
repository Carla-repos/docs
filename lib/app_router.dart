import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'docs_content.dart';
import 'docs_page.dart';
import 'home_page.dart';

CustomTransitionPage<void> _fade(GoRouterState s, Widget child) =>
    CustomTransitionPage<void>(
      key: s.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 350),
      transitionsBuilder: (_, anim, __, c) =>
          FadeTransition(opacity: anim, child: c),
    );

String? _validBook(GoRouterState s) =>
    allBooks.any((b) => b.id == s.pathParameters['book']) ? null : '/';

final router = GoRouter(
  routes: [
    GoRoute(path: '/', pageBuilder: (c, s) => _fade(s, const HomePage())),
    GoRoute(
      path: '/docs/:book',
      redirect: (c, s) => _validBook(s),
      pageBuilder: (c, s) =>
          _fade(s, DocsGate(bookId: s.pathParameters['book']!)),
    ),
    GoRoute(
      path: '/docs/:book/:entry',
      redirect: (c, s) => _validBook(s),
      pageBuilder: (c, s) => _fade(
        s,
        DocsGate(
          bookId: s.pathParameters['book']!,
          entryId: s.pathParameters['entry'],
        ),
      ),
    ),
  ],
  errorPageBuilder: (c, s) => _fade(s, const HomePage()),
);
