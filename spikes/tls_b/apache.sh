#!/bin/bash
set -euo pipefail
mkdir -p www
printf 'B!\n' >www/ok
cat >httpd.conf <<EOF
ServerRoot "$PWD"
PidFile "$PWD/httpd.pid"
DefaultRuntimeDir "$PWD"
ErrorLog "$PWD/httpd.log"
LogLevel warn
LoadModule mpm_event_module /usr/libexec/apache2/mod_mpm_event.so
LoadModule unixd_module /usr/libexec/apache2/mod_unixd.so
LoadModule authz_core_module /usr/libexec/apache2/mod_authz_core.so
LoadModule authz_host_module /usr/libexec/apache2/mod_authz_host.so
LoadModule log_config_module /usr/libexec/apache2/mod_log_config.so
LoadModule ssl_module /usr/libexec/apache2/mod_ssl.so
LoadModule proxy_module /usr/libexec/apache2/mod_proxy.so
LoadModule proxy_connect_module /usr/libexec/apache2/mod_proxy_connect.so
LoadModule status_module /usr/libexec/apache2/mod_status.so
ServerName 127.0.0.1
Listen 127.0.0.1:54833
Listen 127.0.0.1:54834
ServerLimit 10
ThreadLimit 80
StartServers 8
ThreadsPerChild 80
MinSpareThreads 64
MaxSpareThreads 800
MaxRequestWorkers 800
KeepAlive On
MaxKeepAliveRequests 0
KeepAliveTimeout 15
Timeout 15
ExtendedStatus On
DocumentRoot "$PWD/www"
<Directory />
    Require all denied
</Directory>
<Directory "$PWD/www">
    Require all granted
</Directory>
<VirtualHost 127.0.0.1:54833>
    SSLEngine On
    SSLCertificateFile "$PWD/server.pem"
    SSLCertificateKeyFile "$PWD/server.key"
    SSLProtocol -all +TLSv1.2 +TLSv1.3
    <Location /status>
        SetHandler server-status
        Require ip 127.0.0.1
    </Location>
</VirtualHost>
<VirtualHost 127.0.0.1:54834>
    ProxyRequests On
    AllowCONNECT 54832
    <Proxy "*">
        Require expr "%{THE_REQUEST} == 'CONNECT 127.0.0.1:54832 HTTP/1.1'"
    </Proxy>
    CustomLog "$PWD/proxy.log" "%r %>s"
</VirtualHost>
EOF
exec /usr/sbin/httpd -DFOREGROUND -f "$PWD/httpd.conf"
