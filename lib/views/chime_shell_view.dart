import 'package:chime/views/chime_card_view.dart';
import 'package:flutter/material.dart';

class ChimeShellView extends StatelessWidget {
  const ChimeShellView({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(color: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SizedBox.expand(
          child: ChimeCardView(),
        ),
      ),
    );
  }
}
