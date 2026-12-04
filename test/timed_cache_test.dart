import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:healthphplus/services/timed_cache.dart';

void main() {
  test('reuses a successful value until an explicit refresh', () async {
    final cache = TimedCache<int>(const Duration(minutes: 1));
    var loads = 0;

    Future<int> load() async => ++loads;

    expect(await cache.get('report', load), 1);
    expect(await cache.get('report', load), 1);
    expect(await cache.get('report', load, forceRefresh: true), 2);
    expect(loads, 2);
  });

  test('shares an in-flight request for the same key', () async {
    final cache = TimedCache<int>(const Duration(minutes: 1));
    final result = Completer<int>();
    var loads = 0;

    Future<int> load() {
      loads++;
      return result.future;
    }

    final first = cache.get('alerts', load);
    final second = cache.get('alerts', load);
    expect(loads, 1);

    result.complete(7);
    expect(await first, 7);
    expect(await second, 7);
  });

  test('does not cache failed requests', () async {
    final cache = TimedCache<int>(const Duration(minutes: 1));
    var loads = 0;

    Future<int> load() async {
      loads++;
      if (loads == 1) throw StateError('offline');
      return 9;
    }

    await expectLater(cache.get('weather', load), throwsStateError);
    expect(await cache.get('weather', load), 9);
    expect(loads, 2);
  });

  test('an older request cannot overwrite a forced refresh', () async {
    final cache = TimedCache<int>(const Duration(minutes: 1));
    final oldRequest = Completer<int>();
    final freshRequest = Completer<int>();
    var loads = 0;

    Future<int> load() =>
        loads++ == 0 ? oldRequest.future : freshRequest.future;

    final oldFuture = cache.get('community', load);
    final freshFuture = cache.get('community', load, forceRefresh: true);
    freshRequest.complete(2);
    expect(await freshFuture, 2);
    oldRequest.complete(1);
    expect(await oldFuture, 1);
    expect(await cache.get('community', load), 2);
    expect(loads, 2);
  });
}
