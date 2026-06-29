import 'dart:io';
import 'package:flutter/material.dart';
import 'package:homehub/data/models/offer.dart';
import '../../utils/utils.dart';

class OfferCard extends StatefulWidget {
  final Offer offer;
  final Function()? onClaimPressed;

  const OfferCard({Key? key, required this.offer, this.onClaimPressed})
    : super(key: key);

  @override
  State<OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends State<OfferCard> {
  bool _isClaiming = false;

  Future<void> _handleClaimOffer() async {
    if (_isClaiming) return;

    setState(() => _isClaiming = true);

    try {
      // You can add claim logic here, e.g., save to claimed offers
      // For now, just simulate a delay
      await Future.delayed(const Duration(seconds: 1));

      // Show success message
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Offer claimed successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      // Call the callback if provided
      if (widget.onClaimPressed != null) {
        widget.onClaimPressed!();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to claim offer: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isClaiming = false);
    }
  }

  String _getDaysRemaining() {
    if (widget.offer.expiryDate == null) return 'No expiry';

    final now = DateTime.now();
    final expiry = widget.offer.expiryDate!;

    if (expiry.isBefore(now)) return 'Expired';

    final difference = expiry.difference(now);

    if (difference.inDays > 0) {
      return '${difference.inDays} days left';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours left';
    } else {
      return 'Less than an hour';
    }
  }

  Color _getExpiryColor() {
    if (widget.offer.expiryDate == null) return Colors.blue;

    if (widget.offer.expiryDate!.isBefore(DateTime.now())) {
      return Colors.red;
    }

    final difference = widget.offer.expiryDate!.difference(DateTime.now());
    if (difference.inDays <= 1) {
      return Colors.orange;
    }

    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final isExpired =
        widget.offer.expiryDate?.isBefore(DateTime.now()) ?? false;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Container(
        width: 200,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5A7E8C).withOpacity(0.3),
              offset: const Offset(0, 4),
              blurRadius: 6,
            ),
          ],
          border: isExpired ? Border.all(color: Colors.red, width: 1) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🖼️ Top image - Use offer image if available, otherwise default
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              child:
                  widget.offer.image != null && widget.offer.image!.isNotEmpty
                  ? _buildOfferImage()
                  : _buildDefaultImage(),
            ),

            // 📄 Card content
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔥 Discount Text and Expiry
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '-${widget.offer.reduction.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          color: Color(0xFFFF6700),
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _getExpiryColor().withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _getExpiryColor().withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          _getDaysRemaining(),
                          style: TextStyle(
                            color: _getExpiryColor(),
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  // 🧹 Offer Title
                  Text(
                    widget.offer.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 4),

                  // 👤 Provider name
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.offer.username,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[700],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  // 🟦 Claim Offer Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isExpired || _isClaiming
                          ? null
                          : _handleClaimOffer,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isExpired
                            ? Colors.grey
                            : const Color(0xFF004E98),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                      child: _isClaiming
                          ? const SizedBox(
                              height: 16,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  Colors.white,
                                ),
                              ),
                            )
                          : Text(
                              isExpired ? 'Expired' : loc.claimOffer,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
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

  Widget _buildOfferImage() {
    try {
      final file = File(widget.offer.image!);
      return Image.file(
        file,
        width: double.infinity,
        height: 100,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => _buildDefaultImage(),
      );
    } catch (e) {
      return _buildDefaultImage();
    }
  }

  Widget _buildDefaultImage() {
    return Container(
      width: double.infinity,
      height: 100,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF004E98).withOpacity(0.8),
            const Color(0xFF004E98).withOpacity(0.4),
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.local_offer, size: 40, color: Colors.white),
          const SizedBox(height: 4),
          Text(
            '-${widget.offer.reduction.toStringAsFixed(0)}%',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
