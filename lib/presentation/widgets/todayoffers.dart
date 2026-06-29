import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:homehub/data/models/offer.dart';
import 'package:homehub/logic/cubit/offer_cubit.dart';
import 'package:homehub/logic/cubit/offer_state.dart';
import 'package:homehub/presentation/widgets/offerCards.dart';

class TodayOffersSection extends StatefulWidget {
  const TodayOffersSection({Key? key}) : super(key: key);

  @override
  State<TodayOffersSection> createState() => _TodayOffersSectionState();
}

class _TodayOffersSectionState extends State<TodayOffersSection> {
  bool _isRefreshing = false;

  Future<void> _refreshOffers() async {
    setState(() => _isRefreshing = true);
    await context.read<OfferCubit>().loadOffers();
    setState(() => _isRefreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OfferCubit, OfferState>(
      builder: (context, state) {
        List<Offer> offers = [];
        bool isLoading = false;

        if (state is OfferLoading) {
          isLoading = true;
        } else if (state is OfferLoaded) {
          offers = state.offers;

          // Filter for today's active offers (not expired)
          final now = DateTime.now();
          offers = offers.where((offer) {
            if (offer.expiryDate == null) return true;
            return !offer.expiryDate!.isBefore(now);
          }).toList();

          // Sort by expiry date (soonest first)
          offers.sort((a, b) {
            if (a.expiryDate == null && b.expiryDate == null) return 0;
            if (a.expiryDate == null) return -1;
            if (b.expiryDate == null) return 1;
            return a.expiryDate!.compareTo(b.expiryDate!);
          });
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Today's Offers",
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF004E98),
                  ),
                ),
                Row(
                  children: [
                    if (offers.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(right: 12),
                        child: Text(
                          '${offers.length} available',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    IconButton(
                      icon: _isRefreshing
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF004E98),
                              ),
                            )
                          : Icon(Icons.refresh),
                      color: Color(0xFF004E98),
                      onPressed: _isRefreshing ? null : _refreshOffers,
                      tooltip: 'Refresh offers',
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Content area
            SizedBox(
              height: 260,
              child: _buildContent(isLoading, offers, context),
            ),
          ],
        );
      },
    );
  }

  Widget _buildContent(
    bool isLoading,
    List<Offer> offers,
    BuildContext context,
  ) {
    if (isLoading) {
      return Center(child: CircularProgressIndicator(color: Color(0xFF004E98)));
    }

    if (offers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.local_offer_outlined, size: 60, color: Colors.grey[400]),
            SizedBox(height: 12),
            Text(
              'No offers available today',
              style: TextStyle(color: Colors.grey[600], fontSize: 16),
            ),
            SizedBox(height: 8),
            Text(
              'Check back later for new offers',
              style: TextStyle(color: Colors.grey[500], fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      itemCount: offers.length,
      separatorBuilder: (context, index) => const SizedBox(width: 16),
      itemBuilder: (context, index) {
        return OfferCard(
          offer: offers[index],
          onClaimPressed: null, // No action for claim button
        );
      },
    );
  }
}
