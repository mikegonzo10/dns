#!/bin/bash
# ============================================================
# DNS ONLY - BIND CONFIGURATION SCRIPT - TEAM 13
# ============================================================

TEAM_NUM="13"

# Internal IPs
NS1_IP="192.168.13.12"
WWW_IP="192.168.13.5"
DB1_IP="192.168.13.7"

# External IPs
EXT_NS1_IP="172.18.13.13"
EXT_WWW_IP="172.18.13.13"
EXT_FILES_IP="172.18.14.13"
EXT_SHELL_IP="172.18.14.13"

# ---- END VARIABLES ----

echo "============================================"
echo "STEP 1: Check / Install BIND"
echo "============================================"
if ! systemctl status named &>/dev/null; then
    echo "BIND not found. Installing..."
    sudo dnf install -y bind
else
    echo "BIND already installed."
fi

echo ""
echo "============================================"
echo "STEP 2: Set Ownership of BIND Files"
echo "============================================"
cd /var/named
chown -R named:named *

echo ""
echo "============================================"
echo "STEP 3: Backup Config Files"
echo "============================================"
mkdir -p /root/bind_backup
cp -rp /etc/bind /root/bind_backup/
cp -rp /etc/named.conf /root/bind_backup/
echo "Backups saved to /root/bind_backup/"

echo ""
echo "============================================"
echo "STEP 4: Create Zone Files"
echo "============================================"
cd /etc/bind

# Forward Internal
cp named.empty forward.internal
cat > /etc/bind/forward.internal <<EOF
\$TTL    86400
@       IN      SOA     team13.net root (
                        0       ; Serial
                        604800  ; Refresh
                        86400   ; Retry
                        2419200 ; Expire
                        86400 ) ; Negative Cache TTL
;
@               IN      NS      localhost.localdomain
localhost.localdomain IN A     192.168.13.12
ns1             IN      A       192.168.13.12
www             IN      A       192.168.13.5
db1             IN      A       192.168.13.7
EOF
echo "forward.internal created."

# Reverse Internal
cp named.empty reverse.internal
cat > /etc/bind/reverse.internal <<EOF
\$TTL    86400
@       IN      SOA     team13.net. root.team13.net. (
                        0       ; Serial
                        604800  ; Refresh
                        86400   ; Retry
                        2419200 ; Expire
                        86400 ) ; Negative Cache TTL
;
@       IN      NS      localhost.localdomain.
12      IN      PTR     ns1.team13.net.
7       IN      PTR     db1.team13.net.
5       IN      PTR     www.team13.net.
EOF
echo "reverse.internal created."

# Forward External
cp forward.internal forward.external
cat > /etc/bind/forward.external <<EOF
\$TTL    86400
@       IN      SOA     team13.ncaecybergames.org root (
                        0       ; Serial
                        604800  ; Refresh
                        86400   ; Retry
                        2419200 ; Expire
                        86400 ) ; Negative Cache TTL
;
@               IN      NS      localhost.localdomain
localhost.localdomain IN A     192.168.13.12
ns1             IN      A       172.18.13.13
www             IN      A       172.18.13.13
files           IN      A       172.18.14.13
shell           IN      A       172.18.14.13
EOF
echo "forward.external created."

# Reverse External
cp reverse.internal reverse.external
cat > /etc/bind/reverse.external <<EOF
\$TTL    86400
@       IN      SOA     team13.ncaecybergames.org. root.team13.ncaecybergames.org. (
                        0       ; Serial
                        604800  ; Refresh
                        86400   ; Retry
                        2419200 ; Expire
                        86400 ) ; Negative Cache TTL
;
@       IN      NS      localhost.localdomain.
13.13   IN      PTR     ns1.team13.ncaecybergames.org.
13.13   IN      PTR     www.team13.ncaecybergames.org.
13.14   IN      PTR     files.team13.ncaecybergames.org.
13.14   IN      PTR     shell.team13.ncaecybergames.org.
EOF
echo "reverse.external created."

echo ""
echo "============================================"
echo "STEP 5: Append Zones to /etc/named.conf"
echo "============================================"
cat >> /etc/named.conf <<EOF

zone "team13.ncaecybergames.org" IN {
        type master;
        file "/etc/bind/forward.external";
};

zone "18.172.in-addr.arpa" IN {
        type master;
        file "/etc/bind/reverse.external";
};

zone "team13.net" IN {
        type master;
        file "/etc/bind/forward.internal";
};

zone "13.168.192.in-addr.arpa" IN {
        type master;
        file "/etc/bind/reverse.internal";
};
EOF
echo "named.conf updated."

echo ""
echo "============================================"
echo "STEP 6: Restart BIND"
echo "============================================"
systemctl restart named
systemctl status named --no-pager

echo ""
echo "============================================"
echo "STEP 7: Verify DNS"
echo "============================================"
echo "--- Forward Internal ---"
dig ns1.team13.net
echo "--- Reverse Internal ---"
dig -x 192.168.13.12
echo "--- Forward External ---"
dig ns1.ncaecybergames.org
echo "--- Reverse External ---"
dig -x 172.18.13.13

echo ""
echo "If errors: journalctl -xe"
echo "If firewall issues:"
echo "  systemctl status firewalld"
echo "  firewall-cmd --get-active-zones"
echo "  firewall-cmd --zone=<zone_name> --add-service=dns"
