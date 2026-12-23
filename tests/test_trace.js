// v6.1.63: Tools -> Traceroute: address/DNS validation and tracepath output parsing
const assert = require('assert');
const { load } = require('./extract');
const root = load(process.argv[2], ['normalizeTraceTarget', 'parseTrace']);
let passed = 0;
function t(name, fn) { fn(); passed++; console.log('ok  -', name); }

t('normalizeTraceTarget accepts IPv4, IPv6 and DNS names and rejects other input', () => {
  assert.strictEqual(root.normalizeTraceTarget(' 192.168.001.010 '), '192.168.1.10');
  assert.strictEqual(root.normalizeTraceTarget('1.1.1.1'), '1.1.1.1');
  assert.strictEqual(root.normalizeTraceTarget('Example.COM.'), 'Example.COM');
  assert.strictEqual(root.normalizeTraceTarget('localhost'), 'localhost');
  assert.strictEqual(root.normalizeTraceTarget('xn--bcher-kva.example'), 'xn--bcher-kva.example');
  assert.strictEqual(root.normalizeTraceTarget('2001:DB8::1'), '2001:db8::1');
  assert.strictEqual(root.normalizeTraceTarget('[2001:db8::1]'), '2001:db8::1');
  assert.strictEqual(root.normalizeTraceTarget('::1'), '::1');
  assert.strictEqual(root.normalizeTraceTarget('::ffff:192.0.2.1'), '::ffff:192.0.2.1');
  for (const bad of ['', '   ', '256.1.1.1', '1.2.3', '1.2.3.4.5', '1.1.1.1;id', '-h', 'http://example.com',
    'bad_host.example', '-bad.example', 'bad-.example', 'bad..example', 'a b', '1::2::3', '12345::',
    '1:2:3:4:5:6:7', '1:2:3:4:5:6:7:8:9', 'fe80::1%eth0', '::1:2:3:4:5:6:7:8'])
    assert.strictEqual(root.normalizeTraceTarget(bad), '', 'should reject: ' + bad);
});

t('parseTrace: destination reached, repeated answers merged to lowest RTT', () => {
  const raw = [
    'TARGET example.com 203.0.113.10 4',
    ' 1?: [LOCALHOST]                      pmtu 1500',
    ' 1:  router.lan (192.0.2.1)                            1.200ms ',
    ' 1:  router.lan (192.0.2.1)                            0.900ms ',
    ' 2:  example.com (203.0.113.10)                       12.345ms reached',
    '     Resume: pmtu 1460 hops 2 back 2 ',
    'END 0', ''
  ].join('\n');
  const r = root.parseTrace(raw);
  assert.strictEqual(r.error, '');
  assert.strictEqual(r.target, 'example.com');
  assert.strictEqual(r.resolved, '203.0.113.10');
  assert.strictEqual(r.family, 4);
  assert.strictEqual(r.pmtu, 1460);
  assert.strictEqual(r.status, 'reached');
  assert.strictEqual(r.hops.length, 2);
  assert.deepStrictEqual([r.hops[0].ttl, r.hops[0].ip, r.hops[0].name, r.hops[0].rtt, r.hops[0].reached],
    [1, '192.0.2.1', 'router.lan', 0.9, false]);
  assert.deepStrictEqual([r.hops[1].ttl, r.hops[1].ip, r.hops[1].name, r.hops[1].rtt, r.hops[1].reached],
    [2, '203.0.113.10', 'example.com', 12.345, true]);
  console.log('      ' + r.hops.map(h => h.ttl + ' ' + h.ip + ' ' + h.rtt + 'ms').join(' | '));
});

t('parseTrace: no reply, asymm, path MTU change and hop limit', () => {
  const raw = [
    'TARGET 192.0.2.50 192.0.2.50 4',
    ' 1?: [LOCALHOST]                      pmtu 1500',
    ' 1:  192.0.2.1 (192.0.2.1)   1.000ms',
    ' 2:  no reply',
    ' 3:  router3.example (198.51.100.3)   8.5ms asymm 4',
    ' 3:  router3.example (198.51.100.3)   7.5ms asymm 4',
    '     Too many hops: pmtu 1400',
    '     Resume: pmtu 1400 ',
    'END 0', ''
  ].join('\n');
  const r = root.parseTrace(raw);
  assert.strictEqual(r.error, '');
  assert.strictEqual(r.pmtu, 1400);
  assert.strictEqual(r.status, 'maxhops');
  assert.strictEqual(r.hops.length, 3);
  assert.deepStrictEqual([r.hops[1].ttl, r.hops[1].ip, r.hops[1].rtt], [2, '*', -1]);
  assert.deepStrictEqual([r.hops[2].ttl, r.hops[2].ip, r.hops[2].name, r.hops[2].rtt, r.hops[2].asymm],
    [3, '198.51.100.3', 'router3.example', 7.5, 4]);
});

t('parseTrace: IPv6, first [LOCALHOST] line and duplicate route lines', () => {
  const raw = [
    'TARGET 2001:db8::1 2001:db8::1 6',
    ' 1?: [LOCALHOST]                        0.011ms pmtu 1500',
    ' 1:  localhost (2001:db8::1)            0.050ms reached',
    ' 1:  localhost (2001:db8::1)            0.029ms reached',
    '     Resume: pmtu 1500 hops 1 back 1 ',
    'END 0', ''
  ].join('\n');
  const r = root.parseTrace(raw);
  assert.strictEqual(r.error, '');
  assert.strictEqual(r.family, 6);
  assert.strictEqual(r.pmtu, 1500);
  assert.strictEqual(r.status, 'reached');
  assert.strictEqual(r.hops.length, 1);
  assert.strictEqual(r.hops[0].rtt, 0.029);
  assert.strictEqual(r.hops[0].reached, true);
});

t('parseTrace: error codes and failures', () => {
  assert.strictEqual(root.parseTrace('ERROR resolve\n').error, 'Could not resolve the DNS name');
  assert.strictEqual(root.parseTrace('ERROR missing\n').error, 'Traceroute needs tracepath (package iputils-tracepath).');
  assert.strictEqual(root.parseTrace('ERROR invalid\n').error, 'Enter an IP address or DNS name, e.g. 1.1.1.1 or example.com');
  assert.strictEqual(root.parseTrace('ERROR command\n').error, 'Traceroute failed');
  assert.strictEqual(root.parseTrace('').error, 'Traceroute failed');
  assert.strictEqual(root.parseTrace('TARGET 192.0.2.1 192.0.2.1 4\nEND 0\n').error, 'Traceroute failed');
  const failed = root.parseTrace([
    'TARGET unreachable.example 203.0.113.55 4',
    ' 1:  router.lan (192.0.2.1) 0.900ms',
    ' 2:  203.0.113.55 (203.0.113.55) 5.900ms !H',
    'END 1', ''
  ].join('\n'));
  assert.strictEqual(failed.error, '');
  assert.strictEqual(failed.status, 'failed');
  assert.strictEqual(failed.hops.length, 2);
  assert.strictEqual(failed.hops[1].code, '!H');
});

t('parseTrace: timeout with and without partial hops', () => {
  const partial = root.parseTrace([
    'TARGET 192.0.2.50 192.0.2.50 4',
    ' 1:  router.lan (192.0.2.1) 1.500ms',
    'END timeout', ''
  ].join('\n'));
  assert.strictEqual(partial.error, '');
  assert.strictEqual(partial.status, 'timeout');
  assert.strictEqual(partial.hops.length, 1);
  const empty = root.parseTrace('TARGET 192.0.2.50 192.0.2.50 4\nEND timeout\n');
  assert.strictEqual(empty.error, 'Trace timed out');
  assert.strictEqual(empty.hops.length, 0);
});

console.log(`\n${passed} passed`);
