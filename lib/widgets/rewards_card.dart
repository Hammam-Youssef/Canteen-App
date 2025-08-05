// lib/widgets/rewards_card.dart (Revised - using IconData)

import 'package:flutter/material.dart';

class RewardsCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData? iconData; // Changed to nullable IconData
  final Color iconColor; // Color for the icon itself
  final Color iconBackgroundColor; // Background color for the icon circle
  // Removed ImageProvider iconImage, as we are defaulting to IconData

  const RewardsCard({
    Key? key,
    required this.title,
    required this.value,
    this.iconData, // No longer required, can be null
    this.iconColor = Colors.deepPurple, // Default icon color
    this.iconBackgroundColor = Colors.transparent, // Default icon background color
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          children: [
            // Icon Container
            Container(
              padding: const EdgeInsets.all(10.0), // Padding inside the circle
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: iconBackgroundColor, // Dynamic background color
              ),
              child: iconData != null
                  ? Icon(iconData, size: 30, color: iconColor)
                  : const SizedBox(width: 30, height: 30), // Placeholder if no iconData
            ),
            const SizedBox(width: 15),
            // Text Content (Title and Value)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}