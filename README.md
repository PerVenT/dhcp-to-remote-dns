# DHCP to Remote DNS update script (RFC 2136)

A MikroTik RouterOS script that automatically synchronizes DHCP client hostnames to a remote DNS server using secure dynamic DNS updates (TSIG-authenticated).

## Overview

This script is a **module component** of a complete framework by **Christian Hesse** (@christian-hesse). It operates exclusively as part of the main framework and cannot function independently.

## Requirements

- MikroTik RouterOS v7.15
- Main framework script installed
- Remote DNS server with TSIG support (e.g., Technitium DNS)
- Network connectivity to DNS server on port 53/tcp

## Installation

### Step 1: Create the Script in MikroTik

1. **Via WinBox:**
   - Navigate to: `System → Scripts`
   - Click `+ New`
   - Name: `dhcp-to-remote-dns`
   - Source: Paste the script content
   - Click `Apply` then `OK`

2. **Via Terminal:**
   ```bash
   /system script add name=dhcp-to-remote-dns source=[paste script content]
   ```

### Step 2: Configure Variables

Edit the script and configure these variables:

```bash
:local remoteDnsIP "192.168.1.10"          # Remote DNS server IP
:local tsigKeyName "mikrotik-key"         # TSIG key name from DNS server
:local tsigSecret "your-base64-secret"    # TSIG secret (base64 encoded)
:local defaultTTL 300                           # TTL in seconds

:global Domain; # <- This variable must be defined in Global Environment 
```

### Step 3: Schedule the Script

**Via WinBox:**
- Navigate to: `System → Scheduler`
- Click `+ New`
- Name: `dhcp-to-remote-dns-sync`
- On Event: `dhcp-to-remote-dns`
- Interval: `00:05:00` (adjust as needed)
- Click `Apply` then `OK`

**Via Terminal:**
```bash
/system scheduler add name=dhcp-to-remote-dns-sync \
  on-event=dhcp-to-remote-dns interval=00:05:00 disabled=no
```

## DNS Server Configuration (Technitium DNS)

### Phase 1: Configure Technitium DNS server (Receiver)

Before MikroTik can send updates, Technitium DNS must be configured to receive them, know your zone, and trust your router.

#### 1. Create an Authoritative Zone

1. Open Technitium DNS web interface
2. Navigate to: `Zones → Add Zone`
3. Configure:
   - **Domain Name:** `home.lab` (your local zone name)
   - **Zone Type:** `Primary Zone`
4. Click `Add`

#### 2. Create TSIG Key (Authentication Password)

This secret key proves that updates come from your MikroTik.

1. Navigate to: `Settings → TSIG → Add Key`
2. Configure:
   - **Key Name:** `mikrotik-key` (unique identifier/"username")
   - **Algorithm:** `hmac-md5` (MikroTik supports only this type)
   - **Secret:** Your password in base64 encoding
3. Click `Add`

**To generate a base64 secret:**
```bash
# Linux/Mac
echo -n "your-password" | base64

# Or use an online tool: https://www.base64encode.org/
```

#### 3. Enable Dynamic Updates for Your Zone

1. Return to `Zones` list and click your zone (`home.lab`)
2. Select `Zone Options`
3. Find `Dynamic Updates` section
4. Configure:
   - **Allow Dynamic Updates:** Change from `Deny` to `Use Specified Network Access Control List (ACL)`
   - **Network Access Control List (ACL):** Enter your router IP (e.g., `192.168.88.1`)
     - This ensures even if the key is compromised, updates only accept from this IP

5. **Security Policy:**
   - Click `Add` under Security Policy
   - **TSIG Key Name:** Select your created TSIG key
   - **Domain Name:** `*.home.lab.` (allows updating all subdomains)
   - **Allowed Record Types:** `A` (safe option) or `ANY` (RouterOS only creates A records anyway)

6. Click `Save`

✅ **Technitium DNS is now ready to receive secure updates for zone `home.lab`**

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Script not running | Check scheduler is enabled and has correct event name |
| DNS not updating | Verify network connectivity to DNS server on port 53/tcp |
| TSIG authentication fails | Ensure base64 secret is correct and matches key name |
| Records not appearing | Check Technitium DNS zone ACL includes router IP |

## Support

This is a community module. For issues please create tickets in the [main repository]

## License

This project is licensed under GPL-3.0. See the [LICENSE](LICENSE) file for details.