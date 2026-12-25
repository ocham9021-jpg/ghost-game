# 새로 올릴 때마다 폰·컴퓨터가 예전 파일을 쓰지 않게 함 (웹으로 내보낸 뒤에 실행)
import sys, json, re, shutil, os
d, v = sys.argv[1], sys.argv[2][:10]
p = d + '/index.html'
s = open(p, encoding='utf-8').read()
m = re.search(r'const GODOT_CONFIG = (\{.*\});', s)
c = json.loads(m.group(1))
pack = f'index.{v}.pck'
shutil.copy(d + '/index.pck', f'{d}/{pack}')
c['mainPack'] = pack
c['fileSizes'][pack] = os.path.getsize(f'{d}/{pack}')
s = s.replace(m.group(1), json.dumps(c))
assert '<script src="index.js"></script>' in s
check = '''<script>
(function () {
	// 새 버전이 올라와 있으면 그쪽으로 다시 열기
	fetch('version.txt?t=' + Date.now(), { cache: 'no-store' }).then(function (r) { return r.ok ? r.text() : ''; }).then(function (t) {
		t = t.trim();
		if (t && t !== '%s' && new URLSearchParams(location.search).get('v') !== t) { location.replace(location.pathname + '?v=' + t); }
	}).catch(function () {});
})();
</script>
''' % v
s = s.replace('<script src="index.js"></script>', check + f'\t\t<script src="index.js?v={v}"></script>')
open(p, 'w', encoding='utf-8').write(s)
open(d + '/version.txt', 'w').write(v)
