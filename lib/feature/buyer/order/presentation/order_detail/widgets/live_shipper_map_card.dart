import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../../../core/config/firebase_bootstrap.dart';
import '../../../../../../core/services/geocoding_service.dart';
import '../../../../../../core/theme/app_colors.dart';
import '../../../../../../core/widgets/smart_image.dart';

/// Card bản đồ OpenStreetMap theo dõi lộ trình Shipper realtime (Chợ -> Shipper -> Điểm giao)
/// và hiển thị ảnh bằng chứng giao hàng (Proof of Delivery).
class LiveShipperMapCard extends StatelessWidget {
  final String orderId;
  final String marketId;
  final String? shipperName;
  final double? initialShipperLat;
  final double? initialShipperLng;
  final double? deliveryLat;
  final double? deliveryLng;
  final String? proofImageUrl;
  final String status;

  const LiveShipperMapCard({
    super.key,
    required this.orderId,
    this.marketId = 'C01',
    this.shipperName,
    this.initialShipperLat,
    this.initialShipperLng,
    this.deliveryLat,
    this.deliveryLng,
    this.proofImageUrl,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    if (!FirebaseBootstrap.isInitialized) {
      return _buildCard(
        context,
        shipperLat: initialShipperLat,
        shipperLng: initialShipperLng,
        destLat: deliveryLat,
        destLng: deliveryLng,
        proofUrl: proofImageUrl,
        liveStatus: status,
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .doc(orderId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final loc = data?['shipperLocation'] as Map<String, dynamic>?;
        final liveShipLat =
            (loc?['lat'] as num?)?.toDouble() ?? initialShipperLat;
        final liveShipLng =
            (loc?['lng'] as num?)?.toDouble() ?? initialShipperLng;
        final liveDestLat =
            (data?['deliveryLat'] as num?)?.toDouble() ?? deliveryLat;
        final liveDestLng =
            (data?['deliveryLng'] as num?)?.toDouble() ?? deliveryLng;
        final liveProof =
            data?['proofImageUrl']?.toString() ?? proofImageUrl;
        final liveStatus = (data?['status'] ?? status).toString();

        return _buildCard(
          context,
          shipperLat: liveShipLat,
          shipperLng: liveShipLng,
          destLat: liveDestLat,
          destLng: liveDestLng,
          proofUrl: liveProof,
          liveStatus: liveStatus,
        );
      },
    );
  }

  Widget _buildCard(
    BuildContext context, {
    double? shipperLat,
    double? shipperLng,
    double? destLat,
    double? destLng,
    String? proofUrl,
    required String liveStatus,
  }) {
    final market = kMarketCoordinates[marketId] ?? kMarketCoordinates['C01']!;
    final marketPoint = LatLng(market.lat, market.lng);
    final destPoint = LatLng(
      destLat ?? (market.lat + 0.012),
      destLng ?? (market.lng + 0.010),
    );
    final shipperPoint = LatLng(
      shipperLat ?? ((marketPoint.latitude + destPoint.latitude) / 2),
      shipperLng ?? ((marketPoint.longitude + destPoint.longitude) / 2),
    );

    final remainingKm = GeocodingService.calculateDistanceKm(
      shipperPoint.latitude,
      shipperPoint.longitude,
      destPoint.latitude,
      destPoint.longitude,
    );
    final etaMinutes = (remainingKm * 4 + 3).round().clamp(3, 45);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mintBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.delivery_dining_rounded,
                  color: AppColors.primaryLight),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  liveStatus == 'da_giao' || liveStatus == 'hoan_thanh'
                      ? 'Lộ trình & Bằng chứng giao hàng'
                      : 'Theo dõi Shipper trực tiếp',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.forestInk,
                  ),
                ),
              ),
              if (liveStatus != 'da_giao' && liveStatus != 'hoan_thanh')
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.accentOrangeSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Còn ~${remainingKm.toStringAsFixed(1)} km • ~$etaMinutes phút',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.accentOrange,
                    ),
                  ),
                ),
            ],
          ),
          if (shipperName != null && shipperName!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Shipper phụ trách: $shipperName',
              style: const TextStyle(fontSize: 12.5, color: Colors.black54),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            height: 190,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: shipperPoint,
                  initialZoom: 13.8,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.dngo.app',
                  ),
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: [marketPoint, shipperPoint, destPoint],
                        color: AppColors.primaryLight,
                        strokeWidth: 4,
                      ),
                    ],
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: marketPoint,
                        width: 36,
                        height: 36,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: AppColors.accentOrange,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.storefront,
                              color: Colors.white, size: 18),
                        ),
                      ),
                      Marker(
                        point: shipperPoint,
                        width: 40,
                        height: 40,
                        child: Container(
                          decoration: const BoxDecoration(
                            color: AppColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.two_wheeler,
                              color: Colors.white, size: 22),
                        ),
                      ),
                      Marker(
                        point: destPoint,
                        width: 40,
                        height: 40,
                        child: const Icon(Icons.location_on,
                            color: Color(0xFFDC2626), size: 36),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (proofUrl != null && proofUrl.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Text(
              'Ảnh bằng chứng đã giao tận tay:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.forestInk,
              ),
            ),
            const SizedBox(height: 6),
            SmartImage(
              source: proofUrl,
              height: 140,
              width: double.infinity,
              borderRadius: BorderRadius.circular(12),
            ),
          ],
        ],
      ),
    );
  }
}
