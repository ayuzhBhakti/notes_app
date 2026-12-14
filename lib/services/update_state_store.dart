import 'package:shared_preferences/shared_preferences.dart';

import '../models/update_decision.dart';

/// The two facts Play does not keep for the app: which flow it last started
/// (Play reports both as "in progress"), and when the optional update was last
/// offered.
class UpdateStateStore {
  UpdateStateStore();

  static const String _flowKey = 'update_last_flow_v1';
  static const String _offerKey = 'update_last_offer_ms_v1';

  Future<UpdateFlow?> lastFlow() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? name = prefs.getString(_flowKey);
    for (final UpdateFlow flow in UpdateFlow.values) {
      if (flow.name == name) return flow;
    }
    return null;
  }

  Future<void> saveLastFlow(UpdateFlow flow) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_flowKey, flow.name);
  }

  Future<int?> lastOfferMs() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_offerKey);
  }

  Future<void> saveLastOfferMs(int nowMs) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_offerKey, nowMs);
  }
}
