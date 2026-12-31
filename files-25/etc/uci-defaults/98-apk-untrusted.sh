#!/bin/sh
# 首次开机时加入“未签名 apk”开关（默认关闭），仅适用于使用 apk 的版本（25.12）
PM_CALL=/usr/libexec/package-manager-call
command -v apk >/dev/null && [ -f "$PM_CALL" ] || exit 0

if ! grep -q 'allow_untrusted' "$PM_CALL"; then
  sed -i '/\$cmd \$action "\$@" <\/dev\/null/i\
[ "$(uci -q get luci.main.allow_untrusted)" = 1 ] && case "$ipkg_bin $action $*" in "apk add "*/tmp/*.apk*) cmd="$cmd --allow-untrusted" ;; esac' "$PM_CALL"
fi
grep -q -- '--allow-untrusted' "$PM_CALL" || { logger -t untrusted-apk "补丁应用失败"; exit 1; }

mkdir -p /www/luci-static/resources/view /usr/share/luci/menu.d /usr/share/rpcd/acl.d

cat > /www/luci-static/resources/view/untrusted-apk.js <<'EOF'
'use strict';
'require view';
'require form';

return view.extend({
	render: function() {
		var m = new form.Map('luci', '未签名软件包');
		var s = m.section(form.NamedSection, 'main', 'core');
		var o = s.option(form.Flag, 'allow_untrusted', '允许上传安装未签名 apk',
			'仅在安装可信来源的包时开启，用完建议关闭。');
		o.default = '0';
		return m.render();
	}
});
EOF

cat > /usr/share/luci/menu.d/luci-untrusted-apk.json <<'EOF'
{
  "admin/system/untrusted-apk": {
    "title": "未签名包开关",
    "order": 61,
    "action": { "type": "view", "path": "untrusted-apk" },
    "depends": { "acl": [ "luci-untrusted-apk" ] }
  }
}
EOF

cat > /usr/share/rpcd/acl.d/luci-untrusted-apk.json <<'EOF'
{
  "luci-untrusted-apk": {
    "description": "Toggle untrusted apk install",
    "read": { "uci": [ "luci" ] },
    "write": { "uci": [ "luci" ] }
  }
}
EOF
exit 0
