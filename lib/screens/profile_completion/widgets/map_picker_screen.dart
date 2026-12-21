import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/geocoding_service.dart';
import '../../legal/legal.dart';

class MapPickerScreen extends StatefulWidget {
  final LatLng initialLocation;
  final void Function(LatLng, Map<String, String>) onLocationPicked;

  const MapPickerScreen({
    super.key,
    required this.initialLocation,
    required this.onLocationPicked,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  late LatLng _selectedLocation;
  bool _gettingLocation = false;
  GoogleMapController? _mapController;
  Map<String, String> _geoResult = {};
  bool _geocoding = false;

  String get _addressText {
    final r = _geoResult;
    final parts = <String>[
      if (r['street'] != null) r['street']!,
      if (r['street_number'] != null) r['street_number']!,
      if (r['district'] != null) r['district']!,
      if (r['city'] != null) r['city']!,
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    if (r['full_address'] != null && r['full_address']!.isNotEmpty) {
      return r['full_address']!;
    }
    return '${_selectedLocation.latitude}, ${_selectedLocation.longitude}';
  }

  @override
  void initState() {
    super.initState();
    _selectedLocation = widget.initialLocation;
    _locateMe();
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _geocode() async {
    setState(() => _geocoding = true);
    final result = await GeocodingService.reverseGeocode(
      _selectedLocation.latitude,
      _selectedLocation.longitude,
    );
    if (!mounted) return;
    setState(() {
      _geoResult = result;
      _geocoding = false;
    });
  }

  Future<void> _locateMe() async {
    setState(() => _gettingLocation = true);
    try {
      // explains what is read before the system asks
      if (!mounted || !await ensureLocationPermission(context)) {
        if (mounted) setState(() => _gettingLocation = false);
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      setState(() => _selectedLocation = LatLng(pos.latitude, pos.longitude));
      _mapController?.animateCamera(CameraUpdate.newLatLng(_selectedLocation));
      _geocode();
    } catch (_) {}
    if (mounted) setState(() => _gettingLocation = false);
  }

  void _onMapTapped(LatLng latLng) {
    setState(() => _selectedLocation = latLng);
    _geocode();
  }

  void _confirm() {
    final result = Map<String, String>.from(_geoResult);
    if ((result['full_address'] ?? '').isEmpty) {
      result['full_address'] = _addressText;
    }
    widget.onLocationPicked(_selectedLocation, result);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.tr('pick_location')),
        actions: [
          TextButton(
            onPressed: _confirm,
            child: Text(
              loc.tr('confirm'),
              style: const TextStyle(
                color: AppColors.buttonPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  onMapCreated: (c) => _mapController = c,
                  initialCameraPosition: CameraPosition(
                    target: _selectedLocation,
                    zoom: 14,
                  ),
                  onTap: _onMapTapped,
                  markers: {
                    Marker(
                      markerId: const MarkerId('selected'),
                      position: _selectedLocation,
                      draggable: true,
                      onDragEnd: (latLng) {
                        setState(() => _selectedLocation = latLng);
                        _geocode();
                      },
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueRose,
                      ),
                    ),
                  },
                ),
                Positioned(
                  top: 16,
                  right: 16,
                  child: Column(
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'locate',
                        onPressed: _gettingLocation ? null : _locateMe,
                        backgroundColor: AppColors.white,
                        child: _gettingLocation
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.my_location,
                                color: AppColors.primary,
                                size: 20,
                              ),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'zoom_in',
                        onPressed: () => _mapController?.animateCamera(
                          CameraUpdate.zoomIn(),
                        ),
                        backgroundColor: AppColors.white,
                        child: const Icon(
                          Icons.add,
                          color: AppColors.black54,
                          size: 20,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton.small(
                        heroTag: 'zoom_out',
                        onPressed: () => _mapController?.animateCamera(
                          CameraUpdate.zoomOut(),
                        ),
                        backgroundColor: AppColors.white,
                        child: const Icon(
                          Icons.remove,
                          color: AppColors.black54,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_geocoding)
                  const Positioned(
                    top: 16,
                    left: 16,
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_addressText.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: AppColors.white,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.black12,
                    blurRadius: 4,
                    offset: Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    color: AppColors.buttonPrimary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _addressText,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
