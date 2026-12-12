import 'package:flutter/material.dart';
import 'global_smart_search_view.dart';

/// Unified Global Search entry point delegating to the 11-engine
/// royal [GlobalSmartSearchView] so every search icon across Orthodoxia
/// delivers the same rich sacred art, highlights, and instant multi-source results.
class GlobalSearchView extends StatelessWidget {
  final String? initialQuery;

  const GlobalSearchView({super.key, this.initialQuery});

  @override
  Widget build(BuildContext context) {
    return GlobalSmartSearchView(initialQuery: initialQuery);
  }
}
