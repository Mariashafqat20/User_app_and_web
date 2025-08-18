import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:stackfood_multivendor/features/coupon/controllers/coupon_controller.dart';
import 'package:stackfood_multivendor/features/coupon/domain/models/customer_coupon_model.dart'
    as coupon_model;
import 'package:stackfood_multivendor/features/location/controllers/location_controller.dart';
import 'package:stackfood_multivendor/features/restaurant/controllers/restaurant_controller.dart';
import 'package:stackfood_multivendor/common/models/restaurant_model.dart'
    as restaurant_model;
import 'package:stackfood_multivendor/helper/notification_helper.dart';
import 'package:stackfood_multivendor/util/app_constants.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stackfood_multivendor/api/api_client.dart';
import 'package:stackfood_multivendor/features/coupon/domain/reposotories/coupon_repository.dart';
import 'package:stackfood_multivendor/features/coupon/domain/services/coupon_service.dart';

class LocationBackgroundService {
  static final LocationBackgroundService _instance =
      LocationBackgroundService._internal();
  factory LocationBackgroundService() => _instance;
  LocationBackgroundService._internal();

  Timer? _locationTimer;
  Timer? _couponCheckTimer;
  StreamSubscription<Position>? _positionStreamSubscription;
  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final Set<String> _notifiedCoupons = {};
  final Map<String, DateTime> _lastNotificationTime =
      {}; // Track when each coupon was last notified
  static const double _notificationRadius = 2.0; // 2 KM radius
  static const String _lastLocationKey = 'last_location';
  static const String _lastCouponCheckKey = 'last_coupon_check';
  static const String _nearbyCouponsKey = 'nearby_coupons';
  static const Duration _notificationCooldown =
      Duration(minutes: 15); // Cooldown period for notifications

  // Getter for nearby coupons
  List<Map<String, dynamic>> get nearbyCoupons => _nearbyCoupons;
  List<Map<String, dynamic>> _nearbyCoupons = [];
  Position? _lastCheckedPosition;

  Future<void> initialize() async {
    debugPrint('Initializing LocationBackgroundService...');

    // Initialize notifications with explicit channel creation
    try {
      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const InitializationSettings initializationSettings =
          InitializationSettings(
        android: initializationSettingsAndroid,
      );

      await _flutterLocalNotificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          debugPrint('Notification clicked: ${response.payload}');
        },
      );

      // Create notification channel explicitly
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'coupon_channel',
        'Coupon Notifications',
        description: 'Notifications for available coupons',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );

      await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      debugPrint('Notification channel created/verified: ${channel.id}');

      // Initialize coupon data
      await _initializeCouponData();

      debugPrint('Notifications initialized successfully');
    } catch (e) {
      debugPrint('Error initializing notifications: $e');
    }

    // Request location permissions
    LocationPermission permission = await Geolocator.checkPermission();
    debugPrint('Current location permission: $permission');

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      debugPrint('Requested location permission: $permission');
      if (permission == LocationPermission.denied) {
        debugPrint('Location permission denied');
        return;
      }
    }

    // Load saved nearby coupons
    await _loadNearbyCoupons();
    debugPrint('Loaded ${_nearbyCoupons.length} nearby coupons');

    // Start background location tracking
    _startLocationTracking();
    debugPrint('Location tracking started');
  }

  Future<void> _initializeCouponData() async {
    try {
      debugPrint('Initializing coupon data...');

      // Check if CouponController is registered
      if (!Get.isRegistered<CouponController>()) {
        debugPrint('CouponController not registered, registering now...');

        // Create the dependency chain
        final apiClient = Get.find<ApiClient>();
        final couponRepository = CouponRepository(apiClient: apiClient);
        final couponService =
            CouponService(couponRepositoryInterface: couponRepository);

        // Register the controller with its service
        Get.put(CouponController(couponServiceInterface: couponService));
        debugPrint('CouponController registered with dependencies');
      }

      // Get the controller
      final couponController = Get.find<CouponController>();

      // Check if we need to fetch coupons
      if (couponController.customerCouponModel == null) {
        debugPrint('Fetching coupon data...');
        await couponController.getCouponList();
        debugPrint(
            'Coupon data fetched: ${couponController.customerCouponModel?.available?.length ?? 0} available coupons');
      } else {
        debugPrint(
            'Coupon data already available: ${couponController.customerCouponModel?.available?.length ?? 0} available coupons');
      }
    } catch (e) {
      debugPrint('Error initializing coupon data: $e');
      debugPrint('Error stack trace: ${StackTrace.current}');
    }
  }

  void _startLocationTracking() {
    debugPrint('Starting location tracking...');

    // Stop any existing timers and subscriptions
    _locationTimer?.cancel();
    _couponCheckTimer?.cancel();
    _positionStreamSubscription?.cancel();

    // Start continuous location updates to detect movement
    _positionStreamSubscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 20, // Update every 20 meters
      ),
    ).listen((Position position) async {
      try {
        debugPrint(
            'Location update received: ${position.latitude}, ${position.longitude}');

        // Check if user has moved significantly (more than 50 meters)
        if (_lastCheckedPosition != null) {
          final distance = Geolocator.distanceBetween(
            _lastCheckedPosition!.latitude,
            _lastCheckedPosition!.longitude,
            position.latitude,
            position.longitude,
          );

          debugPrint('Distance moved: ${distance.toStringAsFixed(2)} meters');

          // If moved more than 50 meters, reset notifications for that area
          if (distance > 50) {
            debugPrint(
                'Significant movement detected, resetting notification history');
            _notifiedCoupons.clear();
            _lastNotificationTime.clear();
          }
        }

        _lastCheckedPosition = position;
        await _saveLastLocation(position);

        // Update location in LocationController if app is in foreground
        if (Get.isRegistered<LocationController>()) {
          final locationController = Get.find<LocationController>();
          locationController.updatePosition(
            CameraPosition(
              target: LatLng(position.latitude, position.longitude),
              zoom: 16,
            ),
            true,
          );
          debugPrint('Location updated in LocationController');
        }
      } catch (e) {
        debugPrint('Error in location tracking: $e');
      }
    });

    // Start coupon check timer - check every 20 seconds
    debugPrint('Starting coupon check timer (20 second interval)');
    _couponCheckTimer =
        Timer.periodic(const Duration(seconds: 20), (timer) async {
      try {
        debugPrint('Timer triggered - checking for coupons...');
        Position? position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 5),
        );
        if (position != null) {
          debugPrint(
              'Got current position for coupon check: ${position.latitude}, ${position.longitude}');
          await _checkNearbyRestaurantsWithCoupons(position);
        } else {
          debugPrint('Failed to get current position for coupon check');
        }
      } catch (e) {
        debugPrint('Error in coupon check timer: $e');
      }
    });
  }

  Future<void> _saveLastLocation(Position position) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _lastLocationKey,
        jsonEncode({
          'latitude': position.latitude,
          'longitude': position.longitude,
          'timestamp': position.timestamp?.toIso8601String(),
        }));
  }

  Future<Position?> _getLastLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final locationStr = prefs.getString(_lastLocationKey);
    if (locationStr != null) {
      final location = jsonDecode(locationStr);
      return Position(
        latitude: location['latitude'],
        longitude: location['longitude'],
        timestamp: DateTime.parse(location['timestamp']),
        accuracy: 0,
        altitude: 0,
        heading: 0,
        speed: 0,
        speedAccuracy: 0,
        altitudeAccuracy: 0,
        headingAccuracy: 0,
      );
    }
    return null;
  }

  Future<void> _saveNearbyCoupons(List<Map<String, dynamic>> coupons) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_nearbyCouponsKey, jsonEncode(coupons));
    _nearbyCoupons = coupons;
  }

  Future<void> _loadNearbyCoupons() async {
    final prefs = await SharedPreferences.getInstance();
    final couponsStr = prefs.getString(_nearbyCouponsKey);
    if (couponsStr != null) {
      final List<dynamic> decoded = jsonDecode(couponsStr);
      _nearbyCoupons = decoded.cast<Map<String, dynamic>>();
    }
  }

  Future<void> _checkNearbyRestaurantsWithCoupons(Position position) async {
    try {
      debugPrint(
          'Checking for nearby restaurants at: ${position.latitude}, ${position.longitude}');

      final restaurants = await _getNearbyRestaurants(position);
      debugPrint('Found ${restaurants.length} restaurants');

      final coupons = await _getAvailableCoupons();
      debugPrint('Found ${coupons.length} available coupons');

      if (restaurants.isEmpty) {
        debugPrint('No restaurants found in database');
        return;
      }

      if (coupons.isEmpty) {
        debugPrint('No available coupons found');
        return;
      }

      for (final restaurant in restaurants) {
        if (restaurant.latitude != null && restaurant.longitude != null) {
          final restaurantLat = double.parse(restaurant.latitude!);
          final restaurantLng = double.parse(restaurant.longitude!);

          final distance = Geolocator.distanceBetween(
            position.latitude,
            position.longitude,
            restaurantLat,
            restaurantLng,
          );

          debugPrint('Restaurant ${restaurant.name}:');
          debugPrint('  - Distance: ${distance.toStringAsFixed(2)} meters');
          debugPrint(
              '  - Has coupons: ${coupons.any((c) => c.restaurantId == restaurant.id)}');

          // Check if within notification radius (2KM)
          if (distance <= 2000) {
            debugPrint('  - Within 2KM radius');

            // Find valid coupons for this restaurant
            final validCoupons = coupons.where((coupon) {
              final couponId = coupon.id.toString();
              final lastNotified = _lastNotificationTime[couponId];
              final isNotifiedRecently = lastNotified != null &&
                  DateTime.now().difference(lastNotified) <=
                      _notificationCooldown;

              final isValid = coupon.restaurantId == restaurant.id &&
                  coupon.status == 1 &&
                  !isNotifiedRecently;

              debugPrint('  - Coupon ${coupon.code}:');
              debugPrint(
                  '    * Restaurant ID match: ${coupon.restaurantId == restaurant.id}');
              debugPrint('    * Status: ${coupon.status}');
              debugPrint(
                  '    * Last notified: ${lastNotified?.toIso8601String() ?? "Never"}');
              debugPrint('    * Is notified recently: $isNotifiedRecently');
              debugPrint('    * Is valid: $isValid');

              return isValid;
            }).toList();

            debugPrint(
                '  - Found ${validCoupons.length} valid coupons for notification');

            if (validCoupons.isNotEmpty) {
              // Save nearby coupons for display
              final couponsJson = validCoupons.map((c) => c.toJson()).toList();
              await _saveNearbyCouponsJson(couponsJson);

              // Send notification for each valid coupon
              for (final coupon in validCoupons) {
                final couponId = coupon.id.toString();
                final discountText = coupon.discountType == 'percent'
                    ? '${coupon.discount}% off'
                    : '${coupon.discount} off';

                debugPrint(
                    '  - Sending notification for coupon ${coupon.code}');
                debugPrint('    * Title: ${coupon.title}');
                debugPrint('    * Discount: $discountText');

                await _showCouponNotification(
                  restaurant.name ?? 'Restaurant',
                  coupon.title ?? 'Coupon Available',
                  'Use code ${coupon.code} for $discountText',
                  restaurant.logoFullUrl ?? '',
                );

                // Update last notification time
                _lastNotificationTime[couponId] = DateTime.now();
                debugPrint('    * Notification time updated');
              }
            }
          } else {
            debugPrint('  - Outside 2KM radius');
          }
        } else {
          debugPrint('Restaurant ${restaurant.name} has no location data');
        }
      }
    } catch (e) {
      debugPrint('Error checking nearby restaurants: $e');
      debugPrint('Error stack trace: ${StackTrace.current}');
    }
  }

  Future<void> _saveNearbyCouponsJson(
      List<Map<String, dynamic>> couponsJson) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nearby_coupons', jsonEncode(couponsJson));

      // Notify UI to update if app is in foreground
      if (Get.isRegistered<CouponController>()) {
        Get.find<CouponController>().update();
      }
    } catch (e) {
      print('Error saving nearby coupons: $e');
    }
  }

  bool _isCouponValid(coupon_model.Coupon coupon) {
    if (coupon.status != 1) return false;

    DateTime now = DateTime.now();
    DateTime? startDate = DateTime.tryParse(coupon.startDate ?? '');
    DateTime? expireDate = DateTime.tryParse(coupon.expireDate ?? '');

    if (startDate == null || expireDate == null) return false;

    return now.isAfter(startDate) && now.isBefore(expireDate);
  }

  Future<void> _showCouponNotification(
      String restaurantName,
      String couponTitle,
      String couponDescription,
      String restaurantLogo) async {
    try {
      debugPrint('Attempting to show notification for $restaurantName');

      // Ensure channel exists by creating it (this is safe to call multiple times)
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'coupon_channel',
        'Coupon Notifications',
        description: 'Notifications for available coupons',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        showBadge: true,
      );

      await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      String title = 'Coupon Available!';
      String body = 'You have a coupon for $restaurantName nearby!';

      const AndroidNotificationDetails androidPlatformChannelSpecifics =
          AndroidNotificationDetails(
        'coupon_channel',
        'Coupon Notifications',
        channelDescription: 'Notifications for available coupons',
        importance: Importance.high,
        priority: Priority.high,
        showWhen: true,
        enableVibration: true,
        playSound: true,
        styleInformation: BigTextStyleInformation(''),
      );

      const NotificationDetails platformChannelSpecifics = NotificationDetails(
        android: androidPlatformChannelSpecifics,
      );

      final int notificationId =
          DateTime.now().millisecondsSinceEpoch.remainder(100000);

      await _flutterLocalNotificationsPlugin.show(
        notificationId,
        title,
        body,
        platformChannelSpecifics,
        payload: jsonEncode({
          'type': 'coupon',
          'restaurant_name': restaurantName,
          'coupon_title': couponTitle,
          'coupon_description': couponDescription,
          'restaurant_logo': restaurantLogo,
        }),
      );

      debugPrint(
          'Notification shown successfully for $restaurantName with ID: $notificationId');
    } catch (e) {
      debugPrint('Error showing notification: $e');
      debugPrint('Error details: ${e.toString()}');
    }
  }

  Future<void> startService() async {
    // Check if service is already running
    if (_locationTimer?.isActive ?? false) return;

    // Initialize and start tracking
    await initialize();
  }

  Future<void> stopService() async {
    _locationTimer?.cancel();
    _couponCheckTimer?.cancel();
    _positionStreamSubscription?.cancel();
    _notifiedCoupons.clear();
    _lastNotificationTime.clear();
    _lastCheckedPosition = null;
  }

  void dispose() {
    stopService();
  }

  // Method to manually check nearby coupons
  Future<void> checkNearbyCouponsNow() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );
      await _checkNearbyRestaurantsWithCoupons(position);
    } catch (e) {
      debugPrint('Error checking nearby coupons: $e');
    }
  }

  Future<List<restaurant_model.Restaurant>> _getNearbyRestaurants(
      Position position) async {
    List<restaurant_model.Restaurant> restaurants = [];
    try {
      if (Get.isRegistered<RestaurantController>()) {
        restaurants =
            Get.find<RestaurantController>().restaurantModel?.restaurants ?? [];
        debugPrint(
            'Retrieved ${restaurants.length} restaurants from controller');
      } else {
        debugPrint('RestaurantController not registered');
      }
    } catch (e) {
      debugPrint('Error getting nearby restaurants: $e');
    }
    return restaurants;
  }

  Future<List<coupon_model.Coupon>> _getAvailableCoupons() async {
    List<coupon_model.Coupon> coupons = [];
    try {
      if (!Get.isRegistered<CouponController>()) {
        debugPrint('CouponController not registered, initializing...');
        await _initializeCouponData();
      }

      if (Get.isRegistered<CouponController>()) {
        final couponController = Get.find<CouponController>();
        final couponModel = couponController.customerCouponModel;

        if (couponModel == null) {
          debugPrint('No coupon model available, fetching data...');
          await couponController.getCouponList();
          debugPrint(
              'Coupon data fetched: ${couponController.customerCouponModel?.available?.length ?? 0} available coupons');
        }

        coupons = couponController.customerCouponModel?.available ?? [];
        debugPrint(
            'Retrieved ${coupons.length} available coupons from controller');
      } else {
        debugPrint('Failed to register CouponController');
      }
    } catch (e) {
      debugPrint('Error getting available coupons: $e');
    }
    return coupons;
  }
}
