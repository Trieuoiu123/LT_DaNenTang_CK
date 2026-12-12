import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../../../core/services/geocoding_service.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/price_formatter.dart';

class PickedMapLocation {
  final String address;
  final double lat;
  final double lng;
  final double distanceKm;
  final double shippingFee;

  const PickedMapLocation({
    required this.address,
    required this.lat,
    required this.lng,
    required this.distanceKm,
    required this.shippingFee,
  });
}

/// Bottom sheet chọn vị trí giao hàng trực tiếp trên bản đồ OpenStreetMap (`flutter_map`)
/// và tự tính khoảng cách + phí ship theo km từ chợ gần nhất.
Future<PickedMapLocation?> showMapAddressPickerSheet(
  BuildContext context, {
  String marketId = 'C01',
  double? initialLat,
  double? initialLng,
  String? initialAddress,
  GeocodingService? geocodingService,
}) async {
  return showModalBottomSheet<PickedMapLocation>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => _MapAddressPickerSheet(
      marketId: marketId,
      initialLat: initialLat,
      initialLng: initialLng,
      initialAddress: initialAddress,
      geocodingService: geocodingService ?? GeocodingService(),
    ),
  );
}

class _MapAddressPickerSheet extends StatefulWidget {
  final String marketId;
  final double? initialLat;
  final double? initialLng;
  final String? initialAddress;
  final GeocodingService geocodingService;

  const _MapAddressPickerSheet({
    required this.marketId,
    this.initialLat,
    this.initialLng,
    this.initialAddress,
    required this.geocodingService,
  });

  @override
  State<_MapAddressPickerSheet> createState() => _MapAddressPickerSheetState();
}

class _MapAddressPickerSheetState extends State<_MapAddressPickerSheet> {
  final MapController _mapController = MapController();
  late LatLng _marketLatLng;
  late String _marketName;
  late LatLng _selectedLatLng;
  String _address = '';
  bool _isResolving = false;

  @override
  void initState() {
    super.initState();
    final market =
        kMarketCoordinates[widget.marketId] ?? kMarketCoordinates['C01']!;
    _marketLatLng = LatLng(market.lat, market.lng);
    _marketName = market.name;
    _selectedLatLng = LatLng(
      widget.initialLat ?? (market.lat + 0.008),
      widget.initialLng ?? (market.lng + 0.006),
    );
    _address = (widget.initialAddress ?? '').isNotEmpty
        ? widget.initialAddress!
        : 'Chạm lên bản đồ để ghim địa chỉ nhận hàng gần $_marketName';
  }

  Future<void> _onMapTap(LatLng pos) async {
    setState(() {
      _selectedLatLng = pos;
      _isResolving = true;
    });
    final resolved = await widget.geocodingService
        .reverseGeocode(pos.latitude, pos.longitude);
    if (!mounted) return;
    setState(() {
      _isResolving = false;
      _address = (resolved != null && resolved.trim().isNotEmpty)
          ? resolved
          : 'Vị trí (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})';
    });
  }

  @override
  Widget build(BuildContext context) {
    final distanceKm = GeocodingService.calculateDistanceKm(
      _marketLatLng.latitude,
      _marketLatLng.longitude,
      _selectedLatLng.latitude,
      _selectedLatLng.longitude,
    );
    final shippingFee = GeocodingService.calculateShippingFee(
      distanceKm: distanceKm,
      isMarketPickup: false,
    );

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.82,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(
                    Icons.map_rounded,
                    color: AppColors.primaryLight,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ghim địa chỉ nhận hàng ($_marketName)',
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.forestInk,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _selectedLatLng,
                      initialZoom: 14.5,
                      onTap: (_, latLng) => _onMapTap(latLng),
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
                            points: [_marketLatLng, _selectedLatLng],
                            color: AppColors.primaryLight,
                            strokeWidth: 3.5,
                          ),
                        ],
                      ),
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _marketLatLng,
                            width: 44,
                            height: 44,
                            child: Container(
                              decoration: const BoxDecoration(
                                color: AppColors.accentOrange,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.storefront,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                          Marker(
                            point: _selectedLatLng,
                            width: 46,
                            height: 46,
                            child: const Icon(
                              Icons.location_on,
                              color: Color(0xFFDC2626),
                              size: 42,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.mintSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.mintBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.pin_drop_outlined,
                          size: 18,
                          color: AppColors.primaryLight,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _isResolving
                              ? const Text(
                                  'Đang xác định địa chỉ...',
                                  style: TextStyle(fontSize: 13),
                                )
                              : Text(
                                  _address,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.forestInk,
                                  ),
                                ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Khoảng cách từ $_marketName: ${distanceKm.toStringAsFixed(1)} km',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.black54,
                          ),
                        ),
                        Text(
                          'Phí ship: ${PriceFormatter.formatPrice(shippingFee)}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accentOrange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop(
                    PickedMapLocation(
                      address: _address,
                      lat: _selectedLatLng.latitude,
                      lng: _selectedLatLng.longitude,
                      distanceKm: distanceKm,
                      shippingFee: shippingFee,
                    ),
                  );
                },
                icon: const Icon(Icons.check_circle_outline, color: Colors.white),
                label: const Text(
                  'Xác nhận vị trí giao hàng',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLight,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
