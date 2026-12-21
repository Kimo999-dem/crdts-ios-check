import 'package:flutter_test/flutter_test.dart';
import 'package:crdts/services/points_service.dart';

void main() {
  test('a store with no settings (null / empty) gives no settings and never throws', () {
    expect(PointsService.parseSettings(null), isNull);
    expect(PointsService.parseSettings(<String, dynamic>{'data': []}), isNull);
    expect(PointsService.parseSettings(<dynamic>[]), isNull);
  });

  test('the row itself, {data:[row]} and a bare list all give the settings', () {
    final row = {'points_per_currency': '1.00', 'default_point_value': '1.00'};
    expect(PointsService.parseSettings(row)!.pointsPerCurrency, 1);
    expect(PointsService.parseSettings({...row, 'data': [row]})!.pointsPerCurrency, 1);
    expect(PointsService.parseSettings([row])!.defaultPointValue, 1);
  });
}
