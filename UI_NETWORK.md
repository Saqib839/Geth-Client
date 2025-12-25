# Accessing UI from Outside VM

## 🌐 Network Configuration

The UI server is configured to listen on all interfaces (`0.0.0.0`) so it can be accessed from outside the VM.

## 📋 Steps to Access

### 1. Find Your VM IP Address

```bash
# Method 1: Using hostname
hostname -I

# Method 2: Using ip command
ip addr show | grep "inet " | grep -v "127.0.0.1"

# Method 3: Using ifconfig (if available)
ifconfig | grep "inet "
```

### 2. Start the UI Server

```bash
npm run ui
```

The server will show:
- Local access: `http://localhost:3000`
- External access: `http://<VM_IP>:3000`

### 3. Configure Firewall (if needed)

#### Ubuntu/Debian (UFW)
```bash
# Allow port 3000
sudo ufw allow 3000/tcp

# Check status
sudo ufw status
```

#### AWS Security Groups
1. Go to EC2 → Security Groups
2. Select your instance's security group
3. Add inbound rule:
   - Type: Custom TCP
   - Port: 3000
   - Source: Your IP or 0.0.0.0/0 (for testing)

#### Azure Network Security Group
1. Go to Network Security Groups
2. Add inbound security rule:
   - Port: 3000
   - Protocol: TCP
   - Source: Your IP or * (for testing)

#### Google Cloud Firewall
```bash
gcloud compute firewall-rules create allow-ui-port \
    --allow tcp:3000 \
    --source-ranges 0.0.0.0/0 \
    --description "Allow UI access"
```

### 4. Access from Browser

Open your browser and navigate to:
```
http://<VM_IP>:3000
```

Replace `<VM_IP>` with your actual VM IP address.

## 🔒 Security Recommendations

### For Production:

1. **Use HTTPS**: Set up reverse proxy with SSL (see PRODUCTION.md)

2. **Restrict Access**: Instead of `0.0.0.0/0`, allow only specific IPs:
   ```bash
   # AWS Security Group: Use your office/home IP
   # Or use VPN for secure access
   ```

3. **Add Authentication**: Implement login/API keys

4. **Use VPN**: Connect via VPN for secure access

## 🐛 Troubleshooting

### Can't Access from Outside

1. **Check if server is listening on 0.0.0.0**:
   ```bash
   netstat -tlnp | grep 3000
   # Should show: 0.0.0.0:3000
   ```

2. **Check firewall**:
   ```bash
   sudo ufw status
   sudo iptables -L -n | grep 3000
   ```

3. **Check if port is open**:
   ```bash
   # From your local machine
   telnet <VM_IP> 3000
   # Or
   nc -zv <VM_IP> 3000
   ```

4. **Check VM network**:
   ```bash
   # Make sure VM has public IP
   curl ifconfig.me
   ```

### Server Shows "Cannot Connect"

1. **Verify server is running**:
   ```bash
   ps aux | grep "node ui/server.js"
   ```

2. **Check server logs** for errors

3. **Try accessing from VM itself**:
   ```bash
   curl http://localhost:3000
   ```

## 🔧 Environment Variables

You can customize the host and port:

```bash
# Listen on specific IP
export UI_HOST=192.168.1.100
export UI_PORT=8080
npm run ui

# Or in start-ui.sh
UI_HOST=0.0.0.0 UI_PORT=3000 npm run ui
```

## 📝 Quick Reference

```bash
# Start UI (accessible from outside)
npm run ui

# Find VM IP
hostname -I

# Open firewall (Ubuntu)
sudo ufw allow 3000/tcp

# Access from browser
http://<VM_IP>:3000
```

---

**Note**: The UI server now listens on `0.0.0.0:3000` by default, making it accessible from outside the VM once firewall rules are configured.

