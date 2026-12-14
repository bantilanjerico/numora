import 'package:flutter/material.dart';

import '../navigation/routes.dart';
import 'music.dart';

const Map<String, String> kRouteMusic = {
  NumoraRoutes.placeValueDiscover: 'placeValue',
  NumoraRoutes.placeValueExplore: 'placeValue',
  NumoraRoutes.placeValuePractice: 'placeValue',
  NumoraRoutes.placeValuePlay: 'placeValue',
  NumoraRoutes.buildLearn: 'buildNumber',
  NumoraRoutes.buildExplore: 'buildNumber',
  NumoraRoutes.buildSimulate: 'buildNumber',
  NumoraRoutes.buildPlay: 'buildNumber',
  NumoraRoutes.whatsMyNumber: 'whatsMyNumber',
  NumoraRoutes.placeValueChallenge: 'placeValueChallenge',
  NumoraRoutes.additionGame: 'addNumbers',
  NumoraRoutes.regroupingStages: 'regroupingFun',
  NumoraRoutes.regroupingFun: 'regroupingFun',
  NumoraRoutes.numberRace: 'numberRace',
  NumoraRoutes.fallingNumbers: 'fallingNumbers',
};

/// Switches background music as the learner moves between sessions. Unlike
/// per-screen calls this also handles pop/back navigation, so the track always
/// matches the screen the child is looking at.
class MusicRouteObserver extends NavigatorObserver {
  MusicRouteObserver();

  @override
  void didPush(Route route, Route? previousRoute) => _apply(route.settings.name);

  @override
  void didPop(Route route, Route? previousRoute) => _apply(previousRoute?.settings.name);

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) => _apply(newRoute?.settings.name);

  void _apply(String? routeName) {
    if (routeName == null) return;
    final track = kRouteMusic[routeName];
    if (track != null) MusicService.instance.ensurePlaying(track);
  }
}
