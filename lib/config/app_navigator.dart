import 'package:flutter/material.dart';

/// The root navigator, reachable from services that need to route without a
/// BuildContext (e.g. tapping the OS push notification).
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();
