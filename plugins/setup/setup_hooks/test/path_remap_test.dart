import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:setup_hooks/src/path_remap.dart';
import 'package:test/test.dart';

void main() {
  late Directory temp;
  late String home;
  late String checkout;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('path_remap_test');
    home = temp.resolveSymbolicLinksSync();
    checkout = p.join(home, 'checkout');
    Directory(checkout).createSync();
  });

  tearDown(() => temp.deleteSync(recursive: true));

  Map<String, String> environment(
    String triple, [
    Map<String, String> extra = const {},
  ]) => trimmedPathEnvironment(
    checkoutDir: checkout,
    toolchainDir: Directory.current.path,
    targetTriple: triple,
    environment: {'HOME': home, ...extra},
  );

  List<String> rustflags(Map<String, String> env) =>
      env['CARGO_ENCODED_RUSTFLAGS']!.split('\x1f');

  List<String> targetRustflags(Map<String, String> env) =>
      env['CARGO_TARGET_AARCH64_APPLE_DARWIN_RUSTFLAGS']!.split(' ');

  test('maps the specific prefixes after the home directory', () {
    final flags = targetRustflags(environment('aarch64-apple-darwin'));
    expect(flags.first, '--remap-path-prefix=$home=~');
    expect(flags, contains('--remap-path-prefix=$checkout=.'));
    expect(
      flags,
      contains('--remap-path-prefix=${p.join(home, '.cargo')}=/cargo'),
    );
    expect(flags.last, matches(RegExp(r'^--remap-path-prefix=.+=/rustc/\S+$')));
  });

  test('maps the Cargo target directory after the checkout', () {
    final elsewhere = Directory.systemTemp.createTempSync('path_remap_target');
    addTearDown(() => elsewhere.deleteSync(recursive: true));
    final target = p.join(elsewhere.resolveSymbolicLinksSync(), 't');
    for (final (dir, mapped) in [
      (target, target),
      ('relative', p.join(Directory.current.path, 'relative')),
    ]) {
      final env = environment('aarch64-apple-darwin', {
        'CARGO_TARGET_DIR': dir,
      });
      final flags = targetRustflags(env);
      final checkoutAt = flags.indexOf('--remap-path-prefix=$checkout=.');
      final targetAt = flags.indexOf('--remap-path-prefix=$mapped=/target');
      expect(targetAt, greaterThan(checkoutAt), reason: dir);
      expect(checkoutAt, isNot(-1), reason: dir);
      expect(
        env['CFLAGS_aarch64_apple_darwin']!.split(' '),
        contains('-ffile-prefix-map=$mapped=/target'),
        reason: dir,
      );
    }
  });

  test('keeps the flags the caller set', () {
    expect(
      rustflags(environment('aarch64-apple-darwin', {'RUSTFLAGS': '-C a'})),
      containsAllInOrder(['-C', 'a', '--remap-path-prefix=$home=~']),
    );
    expect(
      rustflags(
        environment('aarch64-apple-darwin', {
          'RUSTFLAGS': '-C ignored',
          'CARGO_ENCODED_RUSTFLAGS': '-C\x1fa b',
        }),
      ),
      allOf(containsAllInOrder(['-C', 'a b']), isNot(contains('ignored'))),
    );
    expect(
      environment('aarch64-linux-android', {
        'CFLAGS_aarch64_linux_android': '-O1',
      })['CFLAGS_aarch64_linux_android'],
      startsWith('-O1 -ffile-prefix-map=$home=~'),
    );
  });

  test('gives MSVC no path prefix maps for C', () {
    final env = environment('x86_64-pc-windows-msvc', {
      'CFLAGS_x86_64_pc_windows_msvc': '/W3',
    });
    expect(env['CFLAGS_x86_64_pc_windows_msvc'], '/W3 -DNDEBUG');
    expect(env['CXXFLAGS_x86_64_pc_windows_msvc'], '-DNDEBUG');
  });

  test('defines NDEBUG for C on every target', () {
    for (final triple in const [
      'aarch64-apple-darwin',
      'aarch64-linux-android',
      'x86_64-unknown-linux-gnu',
      'aarch64-pc-windows-msvc',
    ]) {
      final env = environment(triple);
      final under = triple.replaceAll('-', '_');
      for (final name in const ['CFLAGS', 'CXXFLAGS']) {
        expect(env['${name}_$under']!.split(' ').last, '-DNDEBUG');
      }
    }
  });

  test('adds to the target rustflags a Cargo config joins', () {
    final env = environment('aarch64-apple-darwin', {
      'CARGO_TARGET_AARCH64_APPLE_DARWIN_RUSTFLAGS': '-C a',
    });

    expect(env, isNot(contains('CARGO_ENCODED_RUSTFLAGS')));
    expect(
      targetRustflags(env),
      containsAllInOrder(['-C', 'a', '--remap-path-prefix=$home=~']),
    );
  });

  test('encodes the flags when a path has a space', () {
    checkout = p.join(home, 'check out');
    Directory(checkout).createSync();

    final env = environment('aarch64-apple-darwin', {
      'CARGO_TARGET_AARCH64_APPLE_DARWIN_RUSTFLAGS': '-C a',
    });

    expect(
      env.keys,
      isNot(contains('CARGO_TARGET_AARCH64_APPLE_DARWIN_RUSTFLAGS')),
    );
    expect(
      rustflags(env),
      containsAllInOrder(['-C', 'a', '--remap-path-prefix=$checkout=.']),
    );
  });

  test('sets 16KB page size linker flag only for aarch64-linux-android', () {
    const flag = '-Clink-arg=-Wl,-z,max-page-size=16384';
    const arm64Key = 'CARGO_TARGET_AARCH64_LINUX_ANDROID_RUSTFLAGS';

    final arm64Env = environment('aarch64-linux-android');
    expect(arm64Env[arm64Key]!.split(' '), contains(flag));

    final dedupEnv = environment('aarch64-linux-android', {arm64Key: flag});
    final dedupFlags = dedupEnv[arm64Key]!.split(' ');
    expect(dedupFlags.where((item) => item == flag), hasLength(1));

    for (final triple in const [
      'armv7-linux-androideabi',
      'aarch64-apple-darwin',
      'x86_64-unknown-linux-gnu',
      'x86_64-pc-windows-msvc',
    ]) {
      final under = triple.toUpperCase().replaceAll('-', '_');
      final key = 'CARGO_TARGET_${under}_RUSTFLAGS';
      final otherFlags = environment(triple)[key]!.split(' ');
      expect(otherFlags, isNot(contains(flag)), reason: triple);
    }
  });
}
