import 'dart:async';
import 'package:flutter/material.dart';
import 'package:homehub/data/dummy/add.dart';
import 'package:homehub/presentation/screens/adds.dart';
// <-- Make sure this import is correct

class FeaturedPropertyCard extends StatefulWidget {
  const FeaturedPropertyCard({Key? key}) : super(key: key);

  @override
  State<FeaturedPropertyCard> createState() => _FeaturedPropertyCardState();
}

class _FeaturedPropertyCardState extends State<FeaturedPropertyCard> {
  int selectedIndex = 0;
  Timer? autoSwitchTimer;

  @override
  void initState() {
    super.initState();

    // Auto-switch property every 1 minute
    autoSwitchTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      setState(() {
        selectedIndex = (selectedIndex + 1) % DummyData.adds.length;
      });
    });
  }

  @override
  void dispose() {
    autoSwitchTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final property = DummyData.adds[selectedIndex];
    final List<String> photos = List<String>.from(property["photos"]);

    return Column(
      children: [
        Stack(
          children: [
            // MAIN IMAGE
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                photos[0],
                width: double.infinity,
                height: 220,
                fit: BoxFit.cover,
              ),
            ),

            // GRADIENT OVERLAY
            Container(
              height: 220,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.6)],
                ),
              ),
            ),

            // PRICE + ADDRESS
            Positioned(
              left: 16,
              bottom: 16,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${property["price"]} DZD',
                    style: const TextStyle(
                      color: Color(0xFFFF6700),
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: Colors.white,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        property["address"],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // BLUE FORWARD ARROW → NAVIGATE TO DETAILS
            Positioned(
              bottom: 16,
              right: 16,
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          PropertyDetailScreen(propertyIndex: selectedIndex),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFF004E98),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
