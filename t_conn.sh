#!/system/bin/sh
printf 'CONNECT api.ipify.org:443 HTTP/1.1\r\nHost: api.ipify.org:443\r\n\r\n' | toybox nc -w 4 172.16.1.1 18080
echo "rc=$?"
