// lib/widgets/custom_app_bar.dart
import 'package:flutter/material.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String userName;
  final Color backgroundColor;
  final List<Widget>? actions;

  const CustomAppBar({
    Key? key,
    required this.userName,
    this.backgroundColor = Colors.deepPurple, // Default color
    this.actions,
  }) : super(key: key);

  @override
  // Explicitly set the preferred size that the Scaffold will use.
  // We'll keep it at 170.0 or 180.0 for ample space.
  Size get preferredSize => const Size.fromHeight(170.0); // Keep this at a sufficient height

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha:0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      // The crucial change: Use a Flexible here, wrapped in an AppBar.
      // Custom AppBar should typically return an AppBar or PreferredSize.
      // Wrapping the Container with PreferredSize will ensure its height is respected.
      child: PreferredSize( // <--- Add PreferredSize here
        preferredSize: preferredSize, // This ensures the Container respects the overall preferred size
        child: Padding( // This padding is inside the PreferredSize
          // Adjusted padding to give more vertical room while considering the full 170px height
          // We aim to have content fit within the new 170px height.
          // Total height = top padding + content height + bottom padding.
          // Let's assume content takes ~80-90px. If padding is 50 top, 20 bottom, that's 70px padding.
          // 70 + 90 = 160. So 170 should be fine with these values.
          padding: const EdgeInsets.only(top: 50.0, left: 20.0, right: 20.0, bottom: 10.0),
          child: Column(
            // Important: Use mainAxisSize.min to allow the Column to size itself to its children,
            // then the PreferredSize will enforce the 170px if the content is smaller,
            // or the FlexibleSpaceBarSettings will handle it.
            mainAxisSize: MainAxisSize.min, // This makes the Column fit its children
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox.shrink(),
                  if (actions != null)
                    Row(children: actions!),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.waving_hand, color: Colors.white, size: 30),
                  const SizedBox(width: 10),
                  Expanded( // This Expanded is good for horizontal space
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Welcome',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          userName,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 18,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}