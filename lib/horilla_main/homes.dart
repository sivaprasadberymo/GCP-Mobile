// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:animated_notch_bottom_bar/animated_notch_bottom_bar/animated_notch_bottom_bar.dart';
// import 'package:flutter_map_animations/flutter_map_animations.dart';
// import 'package:geocoding/geocoding.dart';
// import 'package:internet_connection_checker/internet_connection_checker.dart';
// import 'package:latlong2/latlong.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'package:shimmer/shimmer.dart';
// import 'package:timeago/timeago.dart' as timeago;
// import '../../checkin_checkout/checkin_checkout_views/geofencing.dart';
// import '../checkin_checkout/checkin_checkout_views/checkin_checkout_form.dart';
// import '../employee_views/employee_form.dart';
//
// class HomePage extends StatefulWidget {
//   const HomePage({Key? key}) : super(key: key);
//   @override
//   _HomePageState createState() => _HomePageState();
// }
//
// class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
//   late StreamSubscription subscription;
//   var isDeviceConnected = false;
//   final ScrollController _scrollController = ScrollController();
//
//   // Bottom bar controller
//   final _controller = NotchBottomBarController(index: 0);
//   int _currentIndex = 0;
//
//   // Employee data for profile tab
//   Map<String, dynamic> arguments = {};
//   bool _argumentsLoaded = false;
//
//   bool permissionCheck = false;
//
//   // Phase 1 — blocks UI shimmer until employee name + attendance perm ready
//   bool _isPermissionLoading = true;
//   // Phase 2 — background flags (geo, leave perms etc.)
//   bool _isSecondaryLoading = true;
//
//   bool isLoading = true;
//   bool isAlertSet = false;
//   bool permissionLeaveOverviewCheck = false;
//   bool permissionLeaveTypeCheck = false;
//   bool permissionGeoFencingMapViewCheck = false;
//   bool geoFencingEnabled = false;
//   bool permissionWardCheck = false;
//   bool permissionLeaveAssignCheck = false;
//   bool permissionLeaveRequestCheck = false;
//   bool permissionMyLeaveRequestCheck = false;
//   bool permissionLeaveAllocationCheck = false;
//   int notificationsCount = 0;
//   int maxCount = 5;
//   List<Map<String, dynamic>> notifications = [];
//   Timer? _notificationTimer;
//   int currentPage = 0;
//   List<dynamic> responseDataLocation = [];
//   final List<LocationWithRadius> locations = [];
//   LocationWithRadius? selectedLocation;
//   late final AnimatedMapController _mapController;
//
//   @override
//   void initState() {
//     super.initState();
//     _mapController = AnimatedMapController(vsync: this);
//     _scrollController.addListener(_scrollListener);
//     _initializePermissionsAndData();
//   }
//
//   @override
//   void dispose() {
//     _scrollController.dispose();
//     _notificationTimer?.cancel();
//     _mapController.dispose();
//     super.dispose();
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // PHASE-BASED INIT  ← KEY FIX
//   //
//   // Phase 1 (CRITICAL — fast, 2 calls):
//   //   • prefetchData()       → employee name for welcome card
//   //   • checkAllPermissions()→ attendance permission flag
//   //   After these complete → shimmer disappears, UI renders immediately
//   //
//   // Phase 2 (BACKGROUND — after UI is visible):
//   //   • unreadNotificationsCount()  → quick count first
//   //   • all leave/geo permissions   → parallel
//   //   • fetchNotifications()        → detail list last (heaviest)
//   // ─────────────────────────────────────────────────────────────────────────
//   Future<void> _initializePermissionsAndData() async {
//     // ── Phase 1 ──────────────────────────────────────────────
//     await Future.wait([
//       prefetchData(),
//       checkAllPermissions(),
//     ]);
//
//     if (mounted) {
//       setState(() => _isPermissionLoading = false); // UI shows NOW
//     }
//
//     // ── Phase 2 (fire and forget) ────────────────────────────
//     // Notification count is a single fast call — start it immediately
//     unawaited(unreadNotificationsCount());
//
//     // All permission checks in parallel
//     Future.wait([
//       permissionGeoFencingMapView(),
//       loadGeoFencingPreference(),
//       permissionLeaveOverviewChecks(),
//       permissionLeaveTypeChecks(),
//       permissionLeaveRequestChecks(),
//       permissionLeaveAssignChecks(),
//       permissionWardChecks(),
//     ]).then((_) {
//       if (mounted) setState(() => _isSecondaryLoading = false);
//       // Fetch detailed notification list last (pagination-heavy)
//       fetchNotifications();
//     });
//   }
//
//   Future<void> loadGeoFencingPreference() async {
//     final prefs = await SharedPreferences.getInstance();
//     bool? geoFencing = prefs.getBool("geo_fencing");
//     if (mounted) setState(() => geoFencingEnabled = geoFencing ?? false);
//   }
//
//   Future<void> permissionLeaveOverviewChecks() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     try {
//       var response = await http
//           .get(Uri.parse('$typedServerUrl/api/leave/check-perm/'), headers: {
//         "Content-Type": "application/json",
//         "Authorization": "Bearer $token"
//       })
//           .timeout(const Duration(seconds: 8));
//       if (mounted) {
//         setState(() {
//           if (response.statusCode == 200) permissionLeaveOverviewCheck = true;
//           permissionMyLeaveRequestCheck = true;
//           permissionLeaveAllocationCheck = true;
//         });
//       }
//     } catch (_) {}
//   }
//
//   Future<void> permissionLeaveTypeChecks() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     try {
//       var response = await http
//           .get(Uri.parse('$typedServerUrl/api/leave/check-type/'), headers: {
//         "Content-Type": "application/json",
//         "Authorization": "Bearer $token"
//       })
//           .timeout(const Duration(seconds: 8));
//       if (mounted) {
//         setState(() {
//           if (response.statusCode == 200) permissionLeaveTypeCheck = true;
//           permissionMyLeaveRequestCheck = true;
//           permissionLeaveAllocationCheck = true;
//         });
//       }
//     } catch (_) {}
//   }
//
//   Future<void> permissionGeoFencingMapView() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     try {
//       var response = await http
//           .get(Uri.parse('$typedServerUrl/api/geofencing/setup-check/'),
//           headers: {
//             "Content-Type": "application/json",
//             "Authorization": "Bearer $token"
//           })
//           .timeout(const Duration(seconds: 8));
//       if (mounted) {
//         setState(
//                 () => permissionGeoFencingMapViewCheck = response.statusCode == 200);
//       }
//     } catch (_) {}
//   }
//
//   Future<void> permissionLeaveRequestChecks() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     try {
//       var response = await http
//           .get(Uri.parse('$typedServerUrl/api/leave/check-request/'), headers: {
//         "Content-Type": "application/json",
//         "Authorization": "Bearer $token"
//       })
//           .timeout(const Duration(seconds: 8));
//       if (mounted) {
//         setState(() {
//           if (response.statusCode == 200) permissionLeaveRequestCheck = true;
//           permissionMyLeaveRequestCheck = true;
//           permissionLeaveAllocationCheck = true;
//         });
//       }
//     } catch (_) {}
//   }
//
//   Future<void> permissionLeaveAssignChecks() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     try {
//       var response = await http
//           .get(Uri.parse('$typedServerUrl/api/leave/check-assign/'), headers: {
//         "Content-Type": "application/json",
//         "Authorization": "Bearer $token"
//       })
//           .timeout(const Duration(seconds: 8));
//       if (mounted) {
//         setState(() {
//           if (response.statusCode == 200) permissionLeaveAssignCheck = true;
//           permissionMyLeaveRequestCheck = true;
//           permissionLeaveAllocationCheck = true;
//         });
//       }
//     } catch (_) {}
//   }
//
//   void getConnectivity() {
//     subscription = InternetConnectionChecker().onStatusChange.listen((status) {
//       if (!mounted) return;
//       setState(() {
//         isDeviceConnected = status == InternetConnectionStatus.connected;
//         if (!isDeviceConnected && !isAlertSet) {
//           showSnackBar();
//           isAlertSet = true;
//         } else if (isDeviceConnected && isAlertSet) {
//           isAlertSet = false;
//           ScaffoldMessenger.of(context).hideCurrentSnackBar();
//         }
//       });
//     });
//   }
//
//   void _scrollListener() {
//     if (_scrollController.offset >=
//         _scrollController.position.maxScrollExtent &&
//         !_scrollController.position.outOfRange) {
//       currentPage++;
//       fetchNotifications();
//     }
//   }
//
//   Future<void> fetchData() async {
//     await permissionWardChecks();
//     if (mounted) setState(() {});
//   }
//
//   Future<void> permissionWardChecks() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     try {
//       var response = await http
//           .get(Uri.parse('$typedServerUrl/api/ward/check-ward/'), headers: {
//         "Content-Type": "application/json",
//         "Authorization": "Bearer $token"
//       })
//           .timeout(const Duration(seconds: 8));
//       if (mounted) {
//         setState(() => permissionWardCheck = response.statusCode == 200);
//       }
//     } catch (_) {}
//   }
//
//   Future<void> prefetchData() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     var employeeId = prefs.getInt("employee_id");
//     try {
//       var response = await http
//           .get(
//           Uri.parse(
//               '$typedServerUrl/api/employee/employees/$employeeId'),
//           headers: {
//             "Content-Type": "application/json",
//             "Authorization": "Bearer $token"
//           })
//           .timeout(const Duration(seconds: 10));
//       if (response.statusCode == 200 && mounted) {
//         final d = jsonDecode(response.body);
//         setState(() {
//           arguments = {
//             'employee_id': d['id'] ?? '',
//             'employee_name':
//             '${d['employee_first_name'] ?? ''} ${d['employee_last_name'] ?? ''}',
//             'badge_id': d['badge_id'] ?? '',
//             'email': d['email'] ?? '',
//             'phone': d['phone'] ?? '',
//             'date_of_birth': d['dob'] ?? '',
//             'gender': d['gender'] ?? '',
//             'address': d['address'] ?? '',
//             'country': d['country'] ?? '',
//             'state': d['state'] ?? '',
//             'city': d['city'] ?? '',
//             'qualification': d['qualification'] ?? '',
//             'experience': d['experience'] ?? '',
//             'marital_status': d['marital_status'] ?? '',
//             'children': d['children'] ?? '',
//             'emergency_contact': d['emergency_contact'] ?? '',
//             'emergency_contact_name': d['emergency_contact_name'] ?? '',
//             'employee_work_info_id': d['employee_work_info_id'] ?? '',
//             'employee_bank_details_id': d['employee_bank_details_id'] ?? '',
//             'employee_profile': d['employee_profile'] ?? '',
//             'job_position_name': d['job_position_name'] ?? '',
//           };
//           _argumentsLoaded = true;
//         });
//       }
//     } catch (_) {}
//   }
//
//   // ─────────────────────────────────────────────────────────────────────────
//   // NOTIFICATIONS — only page 1 on init (fast). Full list loads in background.
//   // ─────────────────────────────────────────────────────────────────────────
//   Future<void> fetchNotifications({bool firstPageOnly = true}) async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//
//     List<Map<String, dynamic>> allNotifications = [];
//     int page = 1;
//     bool hasMore = true;
//
//     while (hasMore) {
//       try {
//         var response = await http
//             .get(
//           Uri.parse(
//               '$typedServerUrl/api/notifications/notifications/list/unread?page=$page'),
//           headers: {
//             "Content-Type": "application/json",
//             "Authorization": "Bearer $token"
//           },
//         )
//             .timeout(const Duration(seconds: 10));
//
//         if (response.statusCode == 200) {
//           var data = jsonDecode(response.body);
//           var results = data['results'] as List;
//           if (results.isEmpty) break;
//           allNotifications.addAll(results
//               .where((n) => n['deleted'] == false)
//               .cast<Map<String, dynamic>>());
//
//           // Stop after first page on initial load — much faster startup
//           if (firstPageOnly || data['next'] == null) {
//             hasMore = false;
//           } else {
//             page++;
//           }
//         } else {
//           hasMore = false;
//         }
//       } catch (_) {
//         hasMore = false;
//       }
//     }
//
//     Set<String> unique = allNotifications.map((n) => jsonEncode(n)).toSet();
//     if (mounted) {
//       setState(() {
//         notifications = unique
//             .map((s) => jsonDecode(s))
//             .cast<Map<String, dynamic>>()
//             .toList();
//         notificationsCount = notifications.length;
//         isLoading = false;
//       });
//     }
//   }
//
//   Future<void> unreadNotificationsCount() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     try {
//       var response = await http
//           .get(
//         Uri.parse(
//             '$typedServerUrl/api/notifications/notifications/list/unread'),
//         headers: {
//           "Content-Type": "application/json",
//           "Authorization": "Bearer $token"
//         },
//       )
//           .timeout(const Duration(seconds: 8));
//       if (response.statusCode == 200 && mounted) {
//         setState(() {
//           notificationsCount = jsonDecode(response.body)['count'];
//           isLoading = false;
//         });
//       }
//     } catch (_) {}
//   }
//
//   Future<void> markReadNotification(int notificationId) async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     var response = await http.post(
//         Uri.parse(
//             '$typedServerUrl/api/notifications/notifications/$notificationId/'),
//         headers: {
//           "Content-Type": "application/json",
//           "Authorization": "Bearer $token"
//         });
//     if (response.statusCode == 200 && mounted) {
//       setState(() =>
//           notifications.removeWhere((item) => item['id'] == notificationId));
//       await unreadNotificationsCount();
//       await fetchNotifications();
//     }
//   }
//
//   Future<void> markAllReadNotification() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     var response = await http.post(
//         Uri.parse(
//             '$typedServerUrl/api/notifications/notifications/bulk-read/'),
//         headers: {
//           "Content-Type": "application/json",
//           "Authorization": "Bearer $token"
//         });
//     if (response.statusCode == 200 && mounted) {
//       setState(() => notifications.clear());
//       await unreadNotificationsCount();
//       await fetchNotifications();
//     }
//   }
//
//   Future checkAllPermissions() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     Future<bool> getPerm(String endpoint) async {
//       try {
//         var res = await http
//             .get(Uri.parse('$typedServerUrl$endpoint'), headers: {
//           "Content-Type": "application/json",
//           "Authorization": "Bearer $token"
//         })
//             .timeout(const Duration(seconds: 8));
//         return res.statusCode == 200;
//       } catch (e) {
//         return false;
//       }
//     }
//
//     bool overview =
//     await getPerm("/api/attendance/permission-check/attendance");
//     await prefs.setBool("perm_overview", overview);
//     await prefs.setBool("perm_attendance", true);
//     await prefs.setBool("perm_attendance_request", true);
//     await prefs.setBool("perm_hour_account", true);
//     if (mounted) setState(() => permissionCheck = overview);
//   }
//
//   Future<void> clearAllUnreadNotifications() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     var response = await http.delete(
//         Uri.parse(
//             '$typedServerUrl/api/notifications/notifications/bulk-delete-unread/'),
//         headers: {
//           "Content-Type": "application/json",
//           "Authorization": "Bearer $token"
//         });
//     if (response.statusCode == 200 && mounted) {
//       setState(() => notifications.clear());
//       await unreadNotificationsCount();
//       await fetchNotifications();
//     }
//   }
//
//   Future<void> clearToken(BuildContext context) async {
//     final prefs = await SharedPreferences.getInstance();
//     String? typedServerUrl = prefs.getString("typed_url");
//     await prefs.remove('token');
//     _notificationTimer?.cancel();
//     Navigator.pushNamed(context, '/login', arguments: typedServerUrl);
//   }
//
//   Future<void> enableFaceDetection() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     await http.put(Uri.parse('$typedServerUrl/api/facedetection/config/'),
//         headers: {
//           "Content-Type": "application/json",
//           "Authorization": "Bearer $token"
//         },
//         body: jsonEncode({'start': true}));
//   }
//
//   Future<void> disableFaceDetection() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     await http.put(Uri.parse('$typedServerUrl/api/facedetection/config/'),
//         headers: {
//           "Content-Type": "application/json",
//           "Authorization": "Bearer $token"
//         },
//         body: jsonEncode({'start': false}));
//   }
//
//   Future<bool> getFaceDetection() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     try {
//       var response = await http
//           .get(Uri.parse('$typedServerUrl/api/facedetection/config/'),
//           headers: {
//             "Content-Type": "application/json",
//             "Authorization": "Bearer $token"
//           })
//           .timeout(const Duration(seconds: 8));
//       if (response.statusCode == 200)
//         return jsonDecode(response.body)['start'] ?? false;
//     } catch (_) {}
//     return false;
//   }
//
//   Future<bool?> getGeoFence() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     try {
//       var response = await http
//           .get(Uri.parse('$typedServerUrl/api/geofencing/setup/'), headers: {
//         "Content-Type": "application/json",
//         "Authorization": "Bearer $token"
//       })
//           .timeout(const Duration(seconds: 8));
//       if (response.statusCode == 200 && response.body.isNotEmpty)
//         return jsonDecode(response.body)['start'] ?? false;
//       if (response.statusCode == 404) return null;
//       return false;
//     } catch (e) {
//       return false;
//     }
//   }
//
//   Future<void> enableGeoFenceLocation() async {
//     await getGeoFenceLocation();
//     if (responseDataLocation.isEmpty) return;
//     var locationId = responseDataLocation[0]['id'];
//     final prefs = await SharedPreferences.getInstance();
//     var companyId = prefs.getInt("company_id");
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     await http.put(
//         Uri.parse('$typedServerUrl/api/geofencing/setup/$locationId/'),
//         headers: {
//           "Content-Type": "application/json",
//           "Authorization": "Bearer $token"
//         },
//         body: jsonEncode({
//           'latitude': selectedLocation?.coordinates.latitude,
//           'longitude': selectedLocation?.coordinates.longitude,
//           'radius_in_meters': selectedLocation?.radius,
//           'start': true,
//           'company_id': companyId
//         }));
//   }
//
//   Future<void> disableGeoFenceLocation() async {
//     await getGeoFenceLocation();
//     if (responseDataLocation.isEmpty) return;
//     var locationId = responseDataLocation[0]['id'];
//     final prefs = await SharedPreferences.getInstance();
//     var companyId = prefs.getInt("company_id");
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     await http.put(
//         Uri.parse('$typedServerUrl/api/geofencing/setup/$locationId/'),
//         headers: {
//           "Content-Type": "application/json",
//           "Authorization": "Bearer $token"
//         },
//         body: jsonEncode({
//           'latitude': selectedLocation?.coordinates.latitude,
//           'longitude': selectedLocation?.coordinates.longitude,
//           'radius_in_meters': selectedLocation?.radius,
//           'start': false,
//           'company_id': companyId
//         }));
//   }
//
//   Future<void> getGeoFenceLocation() async {
//     final prefs = await SharedPreferences.getInstance();
//     var token = prefs.getString("token");
//     var typedServerUrl = prefs.getString("typed_url");
//     try {
//       var response = await http
//           .get(Uri.parse('$typedServerUrl/api/geofencing/setup/'), headers: {
//         "Content-Type": "application/json",
//         "Authorization": "Bearer $token"
//       })
//           .timeout(const Duration(seconds: 8));
//       if (response.statusCode == 200) {
//         final data = jsonDecode(response.body);
//         if (data is Map && data.isNotEmpty) {
//           final lat = data['latitude'];
//           final lng = data['longitude'];
//           final rad = data['radius_in_meters'];
//           if (lat != null && lng != null && rad != null) {
//             final locationName = await _getLocationName(lat, lng);
//             final location = LocationWithRadius(
//                 LatLng(lat, lng), locationName, (rad).toDouble());
//             if (mounted) {
//               setState(() {
//                 responseDataLocation = [data];
//                 locations.clear();
//                 locations.add(location);
//                 selectedLocation = location;
//                 _mapController.animateTo(
//                     dest: location.coordinates, zoom: 12.0);
//               });
//             }
//           }
//         }
//       }
//     } catch (e) {
//       debugPrint("Error fetching geofence data: $e");
//     }
//   }
//
//   Future<String> _getLocationName(double latitude, double longitude) async {
//     try {
//       List<Placemark> placemarks =
//       await placemarkFromCoordinates(latitude, longitude);
//       if (placemarks.isNotEmpty) {
//         Placemark place = placemarks[0];
//         String name =
//         "${place.locality ?? ''}, ${place.country ?? ''}".trim();
//         return name.isEmpty ? "Unknown Location" : name;
//       }
//       return "Unknown Location";
//     } catch (e) {
//       return "Unknown Location";
//     }
//   }
//
//   Future<void> showSavedAnimation() async {
//     Map<String, dynamic> jsonData =
//     json.decode('{"imagePath": "Assets/gif22.gif"}');
//     String imagePath = jsonData['imagePath'];
//     if (!mounted) return;
//     showDialog(
//       context: context,
//       builder: (BuildContext dialogContext) {
//         return Dialog(
//           child: SizedBox(
//             height: MediaQuery.of(context).size.height * 0.3,
//             width: MediaQuery.of(context).size.width * 0.85,
//             child: SingleChildScrollView(
//               child: Center(
//                 child: Column(
//                   mainAxisSize: MainAxisSize.min,
//                   children: [
//                     Image.asset(imagePath,
//                         width: 180, height: 180, fit: BoxFit.cover),
//                     const SizedBox(height: 16),
//                     const Text("Values Marked Successfully",
//                         style: TextStyle(
//                             fontSize: 16,
//                             fontWeight: FontWeight.bold,
//                             color: Colors.red)),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//         );
//       },
//     );
//     Future.delayed(const Duration(seconds: 3), () {
//       if (mounted) Navigator.pop(context);
//     });
//   }
//
//   void _showUnreadNotifications(BuildContext context) {
//     showDialog(
//       context: context,
//       builder: (BuildContext context) {
//         return StatefulBuilder(
//           builder: (BuildContext context, StateSetter setState) {
//             return AlertDialog(
//               backgroundColor: Colors.white,
//               title: Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text("Notifications",
//                       style: TextStyle(
//                           fontSize: MediaQuery.of(context).size.width * 0.05,
//                           fontWeight: FontWeight.bold,
//                           color: Colors.black)),
//                   IconButton(
//                       icon: const Icon(Icons.close),
//                       onPressed: () => Navigator.of(context).pop(true)),
//                 ],
//               ),
//               content: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: [
//                       TextButton.icon(
//                         onPressed: () async {
//                           await markAllReadNotification();
//                           Navigator.pop(context);
//                           _showUnreadNotifications(context);
//                         },
//                         icon: Icon(Icons.done_all,
//                             color: const Color(0xFF6B57F0),
//                             size: MediaQuery.of(context).size.width * 0.0357),
//                         label: Text('Mark as Read',
//                             style: TextStyle(
//                                 color: const Color(0xFF6B57F0),
//                                 fontWeight: FontWeight.bold,
//                                 fontSize:
//                                 MediaQuery.of(context).size.width * 0.0368)),
//                       ),
//                       TextButton.icon(
//                         onPressed: () async {
//                           await clearAllUnreadNotifications();
//                           Navigator.pop(context);
//                           _showUnreadNotifications(context);
//                         },
//                         icon: Icon(Icons.clear,
//                             color: const Color(0xFF6B57F0),
//                             size: MediaQuery.of(context).size.width * 0.0357),
//                         label: Text('Clear all',
//                             style: TextStyle(
//                                 color: const Color(0xFF6B57F0),
//                                 fontWeight: FontWeight.bold,
//                                 fontSize:
//                                 MediaQuery.of(context).size.width * 0.0368)),
//                       ),
//                     ],
//                   ),
//                   const SizedBox(height: 16.0),
//                   SizedBox(
//                     width: MediaQuery.of(context).size.width * 0.8,
//                     height: MediaQuery.of(context).size.height * 0.3,
//                     child: Padding(
//                       padding: EdgeInsets.symmetric(
//                           horizontal:
//                           MediaQuery.of(context).size.width * 0.0357),
//                       child: isLoading
//                           ? Shimmer.fromColors(
//                         baseColor: Colors.grey[300]!,
//                         highlightColor: Colors.grey[100]!,
//                         child: ListView.builder(
//                           itemCount: 3,
//                           itemBuilder: (context, index) => Padding(
//                             padding: const EdgeInsets.symmetric(
//                                 vertical: 8.0),
//                             child: Container(
//                                 width: double.infinity,
//                                 height:
//                                 MediaQuery.of(context).size.height *
//                                     0.0616,
//                                 color: Colors.white),
//                           ),
//                         ),
//                       )
//                           : notifications.isEmpty
//                           ? Center(
//                         child: Column(
//                           mainAxisAlignment: MainAxisAlignment.center,
//                           children: [
//                             Icon(Icons.notifications,
//                                 color: Colors.black,
//                                 size: MediaQuery.of(context)
//                                     .size
//                                     .width *
//                                     0.2054),
//                             SizedBox(
//                                 height: MediaQuery.of(context)
//                                     .size
//                                     .height *
//                                     0.0205),
//                             Text(
//                                 "There are no notification records to display",
//                                 style: TextStyle(
//                                     fontSize: MediaQuery.of(context)
//                                         .size
//                                         .width *
//                                         0.0268,
//                                     color: Colors.black,
//                                     fontWeight: FontWeight.bold)),
//                           ],
//                         ),
//                       )
//                           : ListView.builder(
//                         itemCount: notifications.length,
//                         itemBuilder: (context, index) {
//                           final record = notifications[index];
//                           return Padding(
//                             padding: const EdgeInsets.all(4.0),
//                             child: record['verb'] != null
//                                 ? buildListItem(
//                                 context, record, index)
//                                 : const SizedBox.shrink(),
//                           );
//                         },
//                       ),
//                     ),
//                   ),
//                 ],
//               ),
//               actions: [
//                 SizedBox(
//                   width: double.infinity,
//                   child: ElevatedButton(
//                     onPressed: () =>
//                         Navigator.pushNamed(context, '/notifications_list'),
//                     style: ElevatedButton.styleFrom(
//                       padding: EdgeInsets.symmetric(
//                           horizontal:
//                           MediaQuery.of(context).size.width * 0.0134,
//                           vertical:
//                           MediaQuery.of(context).size.width * 0.0134),
//                       backgroundColor: const Color(0xFF6B57F0),
//                       shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(8.0)),
//                       elevation: 0,
//                     ),
//                     child: Text('View all notifications',
//                         style: TextStyle(
//                             color: Colors.white,
//                             fontSize:
//                             MediaQuery.of(context).size.width * 0.0335)),
//                   ),
//                 ),
//               ],
//             );
//           },
//         );
//       },
//     );
//   }
//
//   Widget buildListItem(
//       BuildContext context, Map<String, dynamic> record, int index) {
//     final timestamp = DateTime.parse(record['timestamp']);
//     final timeAgo = timeago.format(timestamp);
//     final user = arguments['employee_name'];
//     return GestureDetector(
//       onTap: () async => setState(() {}),
//       child: Container(
//         decoration: BoxDecoration(
//           border: Border.all(color: Colors.red.shade100),
//           borderRadius: BorderRadius.circular(8.0),
//           color: Colors.red.shade100,
//         ),
//         child: Padding(
//           padding: EdgeInsets.symmetric(
//               vertical: MediaQuery.of(context).size.height * 0.0082),
//           child: Row(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Padding(
//                 padding: const EdgeInsets.only(left: 16.0, top: 6.0),
//                 child: Container(
//                   margin: EdgeInsets.only(
//                       right: MediaQuery.of(context).size.width * 0.0357),
//                   width: MediaQuery.of(context).size.width * 0.0223,
//                   height: MediaQuery.of(context).size.width * 0.0223,
//                   decoration: BoxDecoration(
//                     shape: BoxShape.circle,
//                     color: Colors.red.shade500,
//                     border: Border.all(
//                         color: Colors.grey,
//                         width: MediaQuery.of(context).size.width * 0.0022),
//                   ),
//                 ),
//               ),
//               Expanded(
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Text(record['verb'],
//                         style: TextStyle(
//                             fontSize:
//                             MediaQuery.of(context).size.width * 0.0313,
//                             fontWeight: FontWeight.bold)),
//                     const SizedBox(height: 4.0),
//                     Text('$timeAgo by User $user',
//                         style: TextStyle(
//                             fontSize:
//                             MediaQuery.of(context).size.width * 0.0268)),
//                   ],
//                 ),
//               ),
//               Padding(
//                 padding: const EdgeInsets.all(8.0),
//                 child: GestureDetector(
//                   onTap: () async {
//                     await markReadNotification(record['id']);
//                     Navigator.pop(context);
//                     _showUnreadNotifications(context);
//                   },
//                   child: Icon(Icons.check,
//                       color: Colors.red.shade500, size: 20.0),
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildModuleCard({
//     required IconData icon,
//     required String title,
//     required String subtitle,
//     required VoidCallback onTap,
//   }) {
//     return GestureDetector(
//       onTap: onTap,
//       child: Container(
//         decoration: BoxDecoration(
//             color: const Color(0xFFEEEBFB),
//             borderRadius: BorderRadius.circular(20)),
//         padding: const EdgeInsets.all(20),
//         child: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             Container(
//               width: 52,
//               height: 52,
//               decoration: BoxDecoration(
//                   color: const Color(0xFFCEC7F5),
//                   borderRadius: BorderRadius.circular(14)),
//               child: Icon(icon, color: const Color(0xFF6B57F0), size: 26),
//             ),
//             const Spacer(),
//             Text(title,
//                 style: const TextStyle(
//                     fontSize: 16,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.black87)),
//             const SizedBox(height: 4),
//             Text(subtitle,
//                 style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildHomeBody() {
//     // Phase 1 loading → show shimmer skeleton
//     if (_isPermissionLoading) {
//       return Shimmer.fromColors(
//         baseColor: Colors.grey[300]!,
//         highlightColor: Colors.grey[100]!,
//         child: Padding(
//           padding: const EdgeInsets.all(16.0),
//           child: Column(children: [
//             Container(
//                 width: double.infinity,
//                 height: 180,
//                 decoration: BoxDecoration(
//                     color: Colors.white,
//                     borderRadius: BorderRadius.circular(24))),
//             const SizedBox(height: 20),
//             Container(width: double.infinity, height: 20, color: Colors.white),
//             const SizedBox(height: 12),
//             Row(children: [
//               Expanded(
//                   child: Container(
//                       height: 48,
//                       decoration: BoxDecoration(
//                           color: Colors.white,
//                           borderRadius: BorderRadius.circular(30)))),
//               const SizedBox(width: 12),
//               Expanded(
//                   child: Container(
//                       height: 48,
//                       decoration: BoxDecoration(
//                           color: Colors.white,
//                           borderRadius: BorderRadius.circular(30)))),
//             ]),
//             const SizedBox(height: 20),
//             Expanded(
//               child: GridView.count(
//                 crossAxisCount: 2,
//                 crossAxisSpacing: 14,
//                 mainAxisSpacing: 14,
//                 children: List.generate(
//                     3,
//                         (_) => Container(
//                         decoration: BoxDecoration(
//                             color: Colors.white,
//                             borderRadius: BorderRadius.circular(20)))),
//               ),
//             )
//           ]),
//         ),
//       );
//     }
//
//     final employeeName = arguments['employee_name'] ?? '';
//
//     return SingleChildScrollView(
//       padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           // ── Welcome Card ──────────────────────────────────────
//           Container(
//             width: double.infinity,
//             padding: const EdgeInsets.all(24),
//             decoration: BoxDecoration(
//               gradient: const LinearGradient(
//                 colors: [Color(0xFF7B6CF6), Color(0xFF6B57F0)],
//                 begin: Alignment.topLeft,
//                 end: Alignment.bottomRight,
//               ),
//               borderRadius: BorderRadius.circular(24),
//             ),
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 const Text('Welcome back,',
//                     style: TextStyle(color: Colors.white70, fontSize: 14)),
//                 const SizedBox(height: 4),
//                 Text(
//                   employeeName.isNotEmpty ? employeeName : 'Employee',
//                   style: const TextStyle(
//                       color: Colors.white,
//                       fontSize: 22,
//                       fontWeight: FontWeight.bold),
//                 ),
//                 const SizedBox(height: 20),
//                 Row(
//                   children: [
//                     // Pending Alerts tile
//                     Expanded(
//                       child: Container(
//                         padding: const EdgeInsets.symmetric(
//                             horizontal: 16, vertical: 14),
//                         decoration: BoxDecoration(
//                           color: Colors.white.withOpacity(0.18),
//                           borderRadius: BorderRadius.circular(16),
//                         ),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             const Text('Pending Alerts',
//                                 style: TextStyle(
//                                     color: Colors.white70, fontSize: 12)),
//                             const SizedBox(height: 4),
//                             Text('$notificationsCount',
//                                 style: const TextStyle(
//                                     color: Colors.white,
//                                     fontSize: 22,
//                                     fontWeight: FontWeight.bold)),
//                           ],
//                         ),
//                       ),
//                     ),
//                     const SizedBox(width: 12),
//                     // Geo Fencing tile — micro shimmer during phase 2
//                     Expanded(
//                       child: Container(
//                         padding: const EdgeInsets.symmetric(
//                             horizontal: 16, vertical: 14),
//                         decoration: BoxDecoration(
//                           color: Colors.white.withOpacity(0.18),
//                           borderRadius: BorderRadius.circular(16),
//                         ),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             const Text('Geo Fencing',
//                                 style: TextStyle(
//                                     color: Colors.white70, fontSize: 12)),
//                             const SizedBox(height: 4),
//                             _isSecondaryLoading
//                                 ? Shimmer.fromColors(
//                               baseColor: Colors.white30,
//                               highlightColor: Colors.white54,
//                               child: Container(
//                                   width: 36,
//                                   height: 22,
//                                   decoration: BoxDecoration(
//                                       color: Colors.white,
//                                       borderRadius:
//                                       BorderRadius.circular(4))),
//                             )
//                                 : Text(
//                               geoFencingEnabled ? 'On' : 'Off',
//                               style: const TextStyle(
//                                   color: Colors.white,
//                                   fontSize: 22,
//                                   fontWeight: FontWeight.bold),
//                             ),
//                           ],
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ],
//             ),
//           ),
//
//           const SizedBox(height: 24),
//
//           // ── Quick Actions ─────────────────────────────────────
//           Row(
//             children: [
//               Container(
//                 width: 36,
//                 height: 36,
//                 decoration: BoxDecoration(
//                     color: const Color(0xFFEEEBFB),
//                     borderRadius: BorderRadius.circular(10)),
//                 child:
//                 const Icon(Icons.bolt, color: Color(0xFF6B57F0), size: 20),
//               ),
//               const SizedBox(width: 10),
//               Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   const Text('Quick actions',
//                       style: TextStyle(
//                           fontSize: 16,
//                           fontWeight: FontWeight.bold,
//                           color: Colors.black87)),
//                   Text('Do more with fewer taps',
//                       style:
//                       TextStyle(fontSize: 12, color: Colors.grey.shade500)),
//                 ],
//               ),
//             ],
//           ),
//
//           const SizedBox(height: 14),
//
//           Row(
//             children: [
//               // Hour account button
//               Expanded(
//                 child: GestureDetector(
//                   onTap: () => Navigator.pushNamed(
//                       context, '/employee_hour_account',
//                       arguments: permissionCheck),
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(
//                         vertical: 13, horizontal: 16),
//                     decoration: BoxDecoration(
//                       border: Border.all(
//                           color: const Color(0xFFDDD9FB), width: 1.5),
//                       borderRadius: BorderRadius.circular(30),
//                     ),
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(Icons.access_time_rounded,
//                             color: const Color(0xFF6B57F0), size: 18),
//                         const SizedBox(width: 8),
//                         const Text('Hour account',
//                             style: TextStyle(
//                                 color: Colors.black87,
//                                 fontWeight: FontWeight.w600,
//                                 fontSize: 13)),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 12),
//               // Leave request button
//               Expanded(
//                 child: GestureDetector(
//                   onTap: () {
//                     if (permissionLeaveOverviewCheck)
//                       Navigator.pushNamed(context, '/leave_overview');
//                     else
//                       Navigator.pushNamed(context, '/my_leave_request');
//                   },
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(
//                         vertical: 13, horizontal: 16),
//                     decoration: BoxDecoration(
//                       color: const Color(0xFF6B57F0),
//                       borderRadius: BorderRadius.circular(30),
//                     ),
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         const Icon(Icons.send_rounded,
//                             color: Colors.white, size: 18),
//                         const SizedBox(width: 8),
//                         const Text('Leave request',
//                             style: TextStyle(
//                                 color: Colors.white,
//                                 fontWeight: FontWeight.w600,
//                                 fontSize: 13)),
//                       ],
//                     ),
//                   ),
//                 ),
//               ),
//             ],
//           ),
//
//           const SizedBox(height: 24),
//
//           // ── Modules Header ────────────────────────────────────
//           Row(
//             children: [
//               Container(
//                 width: 36,
//                 height: 36,
//                 decoration: BoxDecoration(
//                     color: const Color(0xFFEEEBFB),
//                     borderRadius: BorderRadius.circular(10)),
//                 child: const Icon(Icons.auto_awesome,
//                     color: Color(0xFF6B57F0), size: 20),
//               ),
//               const SizedBox(width: 10),
//               Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   const Text('Modules',
//                       style: TextStyle(
//                           fontSize: 16,
//                           fontWeight: FontWeight.bold,
//                           color: Colors.black87)),
//                   Text('Your day-to-day toolkit',
//                       style:
//                       TextStyle(fontSize: 12, color: Colors.grey.shade500)),
//                 ],
//               ),
//             ],
//           ),
//
//           const SizedBox(height: 14),
//
//           // ── Modules Grid ──────────────────────────────────────
//           GridView.count(
//             shrinkWrap: true,
//             physics: const NeverScrollableScrollPhysics(),
//             crossAxisCount: 2,
//             crossAxisSpacing: 14,
//             mainAxisSpacing: 14,
//             childAspectRatio: 0.9,
//             children: [
//               _buildModuleCard(
//                 icon: Icons.people_alt_rounded,
//                 title: 'Employees',
//                 subtitle: 'Manage workforce records',
//                 onTap: () => Navigator.pushNamed(context, '/employees_list',
//                     arguments: permissionCheck),
//               ),
//               _buildModuleCard(
//                 icon: Icons.fingerprint,
//                 title: 'Attendance',
//                 subtitle: 'Oversee daily presence',
//                 onTap: () {
//                   if (permissionCheck)
//                     Navigator.pushNamed(context, '/attendance_overview',
//                         arguments: permissionCheck);
//                   else
//                     Navigator.pushNamed(context, '/employee_hour_account',
//                         arguments: permissionCheck);
//                 },
//               ),
//               _buildModuleCard(
//                 icon: Icons.calendar_month_outlined,
//                 title: 'Leaves',
//                 subtitle: 'Approve or request time off',
//                 onTap: () {
//                   if (permissionLeaveOverviewCheck)
//                     Navigator.pushNamed(context, '/leave_overview');
//                   else
//                     Navigator.pushNamed(context, '/my_leave_request');
//                 },
//               ),
//             ],
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildProfileBody() {
//     if (!_argumentsLoaded) {
//       return const Center(
//           child: CircularProgressIndicator(color: Color(0xFF6B57F0)));
//     }
//     return _EmployeeFormWrapper(arguments: arguments);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         forceMaterialTransparency: true,
//         backgroundColor: Colors.white,
//         title: Text(
//           _currentIndex == 0
//               ? 'Modules'
//               : _currentIndex == 1
//               ? 'Check In / Out'
//               : 'Profile',
//           style: const TextStyle(fontWeight: FontWeight.bold),
//         ),
//         automaticallyImplyLeading: false,
//         actions: [
//           if (_isPermissionLoading)
//             Padding(
//               padding: const EdgeInsets.all(8.0),
//               child: Shimmer.fromColors(
//                 baseColor: Colors.grey[300]!,
//                 highlightColor: Colors.grey[100]!,
//                 child: Container(
//                     width: 24,
//                     height: 24,
//                     decoration: const BoxDecoration(
//                         shape: BoxShape.circle, color: Colors.white)),
//               ),
//             )
//           else ...[
//             Visibility(
//               visible: permissionGeoFencingMapViewCheck,
//               child: IconButton(
//                 icon: const Icon(Icons.settings, color: Colors.black),
//                 onPressed: () async {
//                   var faceDetection = await getFaceDetection();
//                   var geoFencingResponse = await getGeoFence();
//                   final prefs = await SharedPreferences.getInstance();
//                   bool geoFencingSetupExists = geoFencingResponse != null;
//                   bool geoFencingEnabledVal =
//                   geoFencingSetupExists ? geoFencingResponse! : false;
//                   prefs.setBool("face_detection", faceDetection);
//                   prefs.setBool("geo_fencing", geoFencingEnabledVal);
//                   showDialog(
//                     context: context,
//                     builder: (context) {
//                       bool tempFaceDetection = faceDetection;
//                       bool tempGeofencing = geoFencingEnabledVal;
//                       bool isGeofencingSetup = geoFencingSetupExists;
//                       return StatefulBuilder(
//                         builder: (context, setState) {
//                           return AlertDialog(
//                             title: const Text('Settings'),
//                             content: Column(
//                               mainAxisSize: MainAxisSize.min,
//                               children: [
//                                 SwitchListTile(
//                                   title: const Text('Face Detection'),
//                                   value: tempFaceDetection,
//                                   onChanged: (val) {
//                                     setState(() => tempFaceDetection = val);
//                                     val
//                                         ? enableFaceDetection()
//                                         : disableFaceDetection();
//                                   },
//                                 ),
//                                 SwitchListTile(
//                                   title: const Text('Geofencing'),
//                                   value: tempGeofencing,
//                                   onChanged: (val) async {
//                                     setState(() => tempGeofencing = val);
//                                     if (!isGeofencingSetup && val) {
//                                       Navigator.pop(context);
//                                       Navigator.push(
//                                           context,
//                                           MaterialPageRoute(
//                                               builder: (context) =>
//                                               const MapScreen()));
//                                       return;
//                                     }
//                                     val
//                                         ? await enableGeoFenceLocation()
//                                         : await disableGeoFenceLocation();
//                                   },
//                                 ),
//                               ],
//                             ),
//                             actions: [
//                               TextButton(
//                                   onPressed: () => Navigator.pop(context),
//                                   child: const Text('Cancel')),
//                               TextButton(
//                                 onPressed: () async {
//                                   final prefs =
//                                   await SharedPreferences.getInstance();
//                                   await prefs.setBool(
//                                       "face_detection", tempFaceDetection);
//                                   await prefs.setBool(
//                                       "geo_fencing", tempGeofencing);
//                                   setState(
//                                           () => geoFencingEnabled = tempGeofencing);
//                                   Navigator.pop(context);
//                                   await showSavedAnimation();
//                                 },
//                                 child: const Text('OK'),
//                               ),
//                             ],
//                           );
//                         },
//                       );
//                     },
//                   );
//                 },
//               ),
//             ),
//             Visibility(
//               visible: permissionGeoFencingMapViewCheck && geoFencingEnabled,
//               child: IconButton(
//                 icon: const Icon(Icons.location_on, color: Colors.black),
//                 onPressed: () => Navigator.push(
//                     context,
//                     MaterialPageRoute(
//                         builder: (context) => const MapScreen())),
//               ),
//             ),
//             Stack(
//               clipBehavior: Clip.none,
//               alignment: Alignment.center,
//               children: [
//                 IconButton(
//                   icon:
//                   const Icon(Icons.notifications, color: Colors.black),
//                   onPressed: () {
//                     Navigator.pushNamed(context, '/notifications_list');
//                     fetchNotifications();
//                     unreadNotificationsCount();
//                   },
//                 ),
//                 if (notificationsCount > 0)
//                   Positioned(
//                     right: 0,
//                     top: 0,
//                     child: Container(
//                       padding: EdgeInsets.symmetric(
//                           horizontal:
//                           MediaQuery.of(context).size.width * 0.012,
//                           vertical:
//                           MediaQuery.of(context).size.width * 0.004),
//                       decoration: const BoxDecoration(
//                           color: Color(0xFF6B57F0), shape: BoxShape.circle),
//                       constraints: BoxConstraints(
//                           minWidth:
//                           MediaQuery.of(context).size.width * 0.032,
//                           minHeight:
//                           MediaQuery.of(context).size.height * 0.016),
//                       child: Center(
//                         child: Text('$notificationsCount',
//                             style: TextStyle(
//                                 color: Colors.white,
//                                 fontSize:
//                                 MediaQuery.of(context).size.width * 0.018,
//                                 fontWeight: FontWeight.bold),
//                             textAlign: TextAlign.center),
//                       ),
//                     ),
//                   ),
//               ],
//             ),
//             IconButton(
//               icon: const Icon(Icons.logout, color: Colors.black),
//               onPressed: () async => await clearToken(context),
//             ),
//           ],
//         ],
//       ),
//
//       body: IndexedStack(
//         index: _currentIndex,
//         children: [
//           _buildHomeBody(),
//           const CheckInCheckOutFormPage(),
//           _buildProfileBody(),
//         ],
//       ),
//
//       extendBody: true,
//
//       bottomNavigationBar: AnimatedNotchBottomBar(
//         notchBottomBarController: _controller,
//         color: const Color(0xFF6B57F0),
//         showLabel: true,
//         notchColor: const Color(0xFF6B57F0),
//         kBottomRadius: 28.0,
//         kIconSize: 24.0,
//         removeMargins: false,
//         bottomBarWidth: MediaQuery.of(context).size.width,
//         durationInMilliSeconds: 300,
//         bottomBarItems: const [
//           BottomBarItem(
//             inActiveItem: Icon(Icons.home_filled, color: Colors.white),
//             activeItem: Icon(Icons.home_filled, color: Colors.white),
//           ),
//           BottomBarItem(
//             inActiveItem: Icon(Icons.update_outlined, color: Colors.white),
//             activeItem: Icon(Icons.update_outlined, color: Colors.white),
//           ),
//           BottomBarItem(
//             inActiveItem: Icon(Icons.person, color: Colors.white),
//             activeItem: Icon(Icons.person, color: Colors.white),
//           ),
//         ],
//         onTap: (index) {
//           setState(() => _currentIndex = index);
//           _controller.index = index;
//         },
//       ),
//     );
//   }
//
//   void showSnackBar() {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         backgroundColor: const Color(0xFF6B57F0),
//         content: const Text('Please check your internet connectivity',
//             style: TextStyle(color: Colors.white)),
//         action: SnackBarAction(
//           backgroundColor: const Color(0xFF6B57F0),
//           label: 'close',
//           textColor: Colors.white,
//           onPressed: () async {
//             if (mounted) setState(() => isAlertSet = false);
//             isDeviceConnected =
//             await InternetConnectionChecker().hasConnection;
//             if (!isDeviceConnected && !isAlertSet) {
//               showSnackBar();
//               if (mounted) setState(() => isAlertSet = true);
//             }
//           },
//         ),
//         duration: const Duration(hours: 1),
//       ),
//     );
//   }
// }
//
// // ─────────────────────────────────────────────────────────────────────────────
// // _EmployeeFormWrapper
// // ─────────────────────────────────────────────────────────────────────────────
// class _EmployeeFormWrapper extends StatelessWidget {
//   final Map<String, dynamic> arguments;
//   const _EmployeeFormWrapper({Key? key, required this.arguments})
//       : super(key: key);
//
//   @override
//   Widget build(BuildContext context) {
//     return Navigator(
//       onGenerateInitialRoutes: (navigator, initialRoute) {
//         return [
//           MaterialPageRoute(
//             settings: RouteSettings(arguments: arguments),
//             builder: (innerContext) => EmployeeFormPage(),
//           ),
//         ];
//       },
//       onPopPage: (route, result) => false,
//     );
//   }
// }
//
// class Home extends StatelessWidget {
//   const Home({Key? key}) : super(key: key);
//   @override
//   Widget build(BuildContext context) =>
//       Container(color: Colors.white, child: const Center(child: Text('Page 1')));
// }
//
// class Overview extends StatelessWidget {
//   const Overview({Key? key}) : super(key: key);
//   @override
//   Widget build(BuildContext context) =>
//       Container(color: Colors.white, child: const Center(child: Text('Page 2')));
// }
//
// class User extends StatelessWidget {
//   const User({Key? key}) : super(key: key);
//   @override
//   Widget build(BuildContext context) =>
//       Container(color: Colors.white, child: const Center(child: Text('Page 3')));
// }