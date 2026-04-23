#!/bin/bash

# 1. Update system and install Apache
sudo yum update -y
sudo yum install -y httpd

# 2. Disable default welcome page (The fix for the Test Page)
sudo rm -f /etc/httpd/conf.d/welcome.conf

# 3. Create the Proxy Config
# This tells Apache: "Send all requests to the Internal Load Balancer"
cat <<EOF > /etc/httpd/conf.d/proxy.conf
<VirtualHost *:80>
    ProxyPreserveHost On
    ProxyPass / http://${internal_alb_dns}/
    ProxyPassReverse / http://${internal_alb_dns}/
</VirtualHost>
EOF

# 4. Give Apache permission to talk to the network (The SELinux fix)
# This is only needed if SELinux is enabled, but safe to run regardless
sudo setsebool -P httpd_can_network_connect 1 || true

# 5. Start Apache and enable it
sudo systemctl restart httpd
sudo systemctl enable httpd
