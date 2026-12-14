// v6.1.61: the IPv4 subnet calculator of the tools panel
const assert = require('assert');
const { load } = require('./extract');
const root = load(process.argv[2], ['ipv4Value', 'ipv4Text', 'ipv4MaskValue', 'ipv4MaskPrefix',
  'parseSubnetInput', 'subnetInfo', 'ipv4Binary', 'ipv4Scope', 'ipv4Class', 'subnetContains',
  'splitSubnets', 'subnetRows', 'subnetReport']);
let passed = 0;
function t(name, fn) { fn(); passed++; console.log('ok  -', name); }

t('ipv4Value: four octets 0-255, nothing else', () => {
  assert.strictEqual(root.ipv4Value('192.168.1.10'), 3232235786);
  assert.strictEqual(root.ipv4Value(' 0.0.0.0 '), 0);
  assert.strictEqual(root.ipv4Value('255.255.255.255'), 4294967295);
  ['256.1.1.1', '1.2.3', '1.2.3.4.5', 'a.b.c.d', '', null, '1.2.3.-1'].forEach(bad => {
    assert.strictEqual(root.ipv4Value(bad), -1, 'should be invalid: ' + bad);
  });
  assert.strictEqual(root.ipv4Text(3232235786), '192.168.1.10');
  assert.strictEqual(root.ipv4Text(4294967295), '255.255.255.255');
  assert.strictEqual(root.ipv4Text(0), '0.0.0.0');
});

t('masks: prefix to dotted and back, non-contiguous rejected', () => {
  assert.strictEqual(root.ipv4MaskValue(0), 0);
  assert.strictEqual(root.ipv4MaskValue(24), 4294967040);
  assert.strictEqual(root.ipv4MaskValue(32), 4294967295);
  assert.strictEqual(root.ipv4MaskValue(33), -1);
  assert.strictEqual(root.ipv4MaskValue('x'), -1);
  assert.strictEqual(root.ipv4MaskPrefix('255.255.255.0'), 24);
  assert.strictEqual(root.ipv4MaskPrefix('0.0.0.0'), 0);
  assert.strictEqual(root.ipv4MaskPrefix('255.255.255.255'), 32);
  assert.strictEqual(root.ipv4MaskPrefix('255.255.0.255'), -1);
  assert.strictEqual(root.ipv4MaskPrefix('255.0.255.0'), -1);
  assert.strictEqual(root.ipv4MaskPrefix('nope'), -1);
});

t('parseSubnetInput: CIDR, dotted mask, space-separated mask, /24 default', () => {
  assert.deepStrictEqual(root.parseSubnetInput('192.168.1.10/24'), {ip: 3232235786, prefix: 24});
  assert.deepStrictEqual(root.parseSubnetInput('192.168.1.10/255.255.255.0'), {ip: 3232235786, prefix: 24});
  assert.deepStrictEqual(root.parseSubnetInput('192.168.1.10 255.255.255.0'), {ip: 3232235786, prefix: 24});
  assert.deepStrictEqual(root.parseSubnetInput('192.168.1.10'), {ip: 3232235786, prefix: 24});
  assert.deepStrictEqual(root.parseSubnetInput('10.1.2.3/0'), {ip: 167838211, prefix: 0});
  ['192.168.1.10/33', '192.168.1.10/-1', '192.168.1.10/255.255.255.1',
   '192.168.1.10/24 extra', '192.168.1.256/24', '192.168.1.10/', ''].forEach(bad => {
    assert.strictEqual(root.parseSubnetInput(bad), null, 'should be invalid: ' + bad);
  });
});

t('subnetInfo: network, usable range, broadcast and counts', () => {
  const i = root.subnetInfo(3232235786, 24);
  assert.strictEqual(root.ipv4Text(i.network), '192.168.1.0');
  assert.strictEqual(root.ipv4Text(i.broadcast), '192.168.1.255');
  assert.strictEqual(root.ipv4Text(i.first), '192.168.1.1');
  assert.strictEqual(root.ipv4Text(i.last), '192.168.1.254');
  assert.strictEqual(root.ipv4Text(i.mask), '255.255.255.0');
  assert.strictEqual(root.ipv4Text(i.wildcard), '0.0.0.255');
  assert.strictEqual(i.total, 256);
  assert.strictEqual(i.usable, 254);
  assert.strictEqual(i.scope, 'Private · 192.168.0.0/16');
  assert.strictEqual(i.klass, 'C');
  assert.strictEqual(i.binary, '11000000.10101000.00000001.00001010');
});

t('/31 and /32: point-to-point and a single address', () => {
  const a = root.subnetInfo(root.ipv4Value('10.0.0.1'), 31);
  assert.strictEqual(root.ipv4Text(a.network), '10.0.0.0');
  assert.strictEqual(root.ipv4Text(a.broadcast), '10.0.0.1');
  assert.strictEqual(a.total, 2);
  assert.strictEqual(a.usable, 2);
  assert.strictEqual(root.ipv4Text(a.first), '10.0.0.0');
  assert.strictEqual(root.ipv4Text(a.last), '10.0.0.1');
  const b = root.subnetInfo(root.ipv4Value('8.8.8.8'), 32);
  assert.strictEqual(root.ipv4Text(b.network), '8.8.8.8');
  assert.strictEqual(b.total, 1);
  assert.strictEqual(b.usable, 1);
  assert.strictEqual(root.ipv4Text(b.first), '8.8.8.8');
});

t('/0 covers the whole IPv4 space', () => {
  const i = root.subnetInfo(root.ipv4Value('1.2.3.4'), 0);
  assert.strictEqual(root.ipv4Text(i.network), '0.0.0.0');
  assert.strictEqual(root.ipv4Text(i.broadcast), '255.255.255.255');
  assert.strictEqual(i.total, 4294967296);
  assert.strictEqual(i.usable, 4294967294);
});

t('ipv4Scope: private, loopback, link-local, CGNAT, multicast, public', () => {
  const s = ip => root.ipv4Scope(root.ipv4Value(ip));
  assert.strictEqual(s('10.1.2.3'), 'Private · 10.0.0.0/8');
  assert.strictEqual(s('172.16.5.5'), 'Private · 172.16.0.0/12');
  assert.strictEqual(s('172.31.255.255'), 'Private · 172.16.0.0/12');
  assert.strictEqual(s('172.15.0.1'), 'Public');
  assert.strictEqual(s('192.168.1.1'), 'Private · 192.168.0.0/16');
  assert.strictEqual(s('127.0.0.1'), 'Loopback · 127.0.0.0/8');
  assert.strictEqual(s('169.254.1.1'), 'Link-local · 169.254.0.0/16');
  assert.strictEqual(s('100.64.0.1'), 'Carrier-grade NAT · 100.64.0.0/10');
  assert.strictEqual(s('224.0.0.1'), 'Multicast · 224.0.0.0/4');
  assert.strictEqual(s('255.255.255.255'), 'Broadcast');
  assert.strictEqual(s('192.0.2.10'), 'Documentation');
  assert.strictEqual(s('8.8.8.8'), 'Public');
  assert.strictEqual(root.ipv4Class(root.ipv4Value('8.8.8.8')), 'A');
  assert.strictEqual(root.ipv4Class(root.ipv4Value('172.16.0.1')), 'B');
  assert.strictEqual(root.ipv4Class(root.ipv4Value('224.0.0.1')), 'D');
});

t('splitSubnets: equal blocks with the right ranges, capped list', () => {
  const sp = root.splitSubnets(root.ipv4Value('192.168.1.0'), 24, 26, 128);
  assert.strictEqual(sp.count, 4);
  assert.strictEqual(sp.shown, 4);
  assert.strictEqual(sp.prefix, 26);
  assert.deepStrictEqual(sp.subnets.map(x => root.ipv4Text(x.network) + '/' + x.prefix),
    ['192.168.1.0/26', '192.168.1.64/26', '192.168.1.128/26', '192.168.1.192/26']);
  assert.strictEqual(root.ipv4Text(sp.subnets[3].broadcast), '192.168.1.255');
  assert.strictEqual(sp.subnets[0].total, 64);
  assert.strictEqual(sp.subnets[0].usable, 62);
  const capped = root.splitSubnets(root.ipv4Value('10.0.0.0'), 8, 16, 10);
  assert.strictEqual(capped.count, 256);
  assert.strictEqual(capped.shown, 10);
  assert.strictEqual(root.splitSubnets(root.ipv4Value('10.0.0.0'), 24, 24), null);
  assert.strictEqual(root.splitSubnets(root.ipv4Value('10.0.0.0'), 24, 33), null);
});

t('subnetContains: the typed address falls into exactly one block', () => {
  const sp = root.splitSubnets(root.ipv4Value('192.168.1.0'), 24, 26, 128);
  const owner = sp.subnets.filter(x => root.subnetContains(x, root.ipv4Value('192.168.1.130')));
  assert.strictEqual(owner.length, 1);
  assert.strictEqual(root.ipv4Text(owner[0].network), '192.168.1.128');
});

t('subnetRows and subnetReport: the same numbers as text', () => {
  const i = root.subnetInfo(root.ipv4Value('192.168.1.10'), 24);
  const rows = root.subnetRows(i);
  assert.deepStrictEqual(rows.map(r => r.k),
    ['Network', 'Netmask', 'Wildcard', 'Hosts', 'Broadcast', 'Addresses', 'Type', 'Binary']);
  assert.strictEqual(rows[0].v, '192.168.1.0/24');
  assert.strictEqual(rows[3].v, '192.168.1.1 – 192.168.1.254');
  assert.strictEqual(rows[5].v, '256 (254 usable)');
  assert.strictEqual(root.subnetReport(i).split('\n')[0], '192.168.1.10/24');
  assert.ok(root.subnetReport(i).indexOf('Netmask: 255.255.255.0') !== -1);
  assert.strictEqual(root.subnetReport(null), '');
});

console.log(`\n${passed} passed`);
