import 'package:flutter/material.dart';

/// Keep short messages and fixed layouts draggable without changing their constraints.
class RefreshViewport extends StatelessWidget {
  const RefreshViewport({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    physics: const AlwaysScrollableScrollPhysics(),
    slivers: [SliverFillRemaining(child: child)],
  );
}

/// Subscribe before dispatch. Closing the bloc also ends the refresh.
Future<void> refreshBloc<S>(
  Stream<S> states,
  VoidCallback reload,
  bool Function(S) completed,
) {
  final done = states.where(completed).take(1).drain<void>();
  reload();
  return done;
}
