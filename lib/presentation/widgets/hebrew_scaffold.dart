import 'package:flutter/material.dart';

/// A scaffold widget with Hebrew RTL support
class HebrewScaffold extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? floatingActionButton;
  final Widget? drawer;
  final Widget? bottomNavigationBar;
  final bool showAppBar;

  const HebrewScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.floatingActionButton,
    this.drawer,
    this.bottomNavigationBar,
    this.showAppBar = true,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: showAppBar
            ? AppBar(
                title: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // App logo
                    Image.asset(
                      'images/logo.png',
                      height: 32,
                      width: 32,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: 12),
                    // Title
                    Text(title),
                  ],
                ),
                actions: actions,
                centerTitle: true,
              )
            : null,
        body: body,
        floatingActionButton: floatingActionButton,
        drawer: drawer,
        bottomNavigationBar: bottomNavigationBar,
      ),
    );
  }
}
