# NOMP Odocrypt Solo Mining Pool

A Dockerized NOMP (Node Open Mining Portal) configured for DigiByte Odocrypt solo mining. This repository solves the significant dependency challenges of running NOMP with modern systems.

## Why This Exists

The original [nomp-odo-pool](https://github.com/MadCatMining/nomp-odo-pool) has severe compatibility issues with modern Node.js and Python versions:

- **Node.js 12+**: The `bignum` native module uses deprecated V8 APIs
- **Python 3**: The bundled `node-gyp` (v3.8.0) uses Python 2 syntax
- **Debian Buster**: EOL, repositories no longer available

This Docker-based solution packages everything needed to run Odocrypt solo mining without fighting dependency hell.

## Features

- **Solo Mining**: Mine directly to your wallet, 0% pool fees
- **Odocrypt Support**: Handles the 10-day algorithm rotation automatically
- **Web Interface**: Stats dashboard on port 8080
- **Docker-based**: Isolated environment, no system pollution
- **FPGA Ready**: Tested with Blackminer F1/F2 series

## Prerequisites

### 1. DigiByte Full Node

You need a synced DigiByte node running on the host machine.

```bash
# Install digibyted (see https://github.com/digibyte/digibyte)
# Ensure your ~/.digibyte/digibyte.conf includes:

server=1
rpcuser=YOUR_RPC_USER
rpcpassword=YOUR_RPC_PASSWORD
rpcallowip=127.0.0.1
rpcallowip=172.16.0.0/12    # Allow Docker containers
rpcbind=0.0.0.0
rpcport=14022
txindex=1
```

Restart digibyted after config changes: `digibyte-cli stop && sleep 5 && digibyted -daemon`

### 2. Docker & Docker Compose

```bash
sudo apt-get update
sudo apt-get install -y docker.io docker-compose
sudo usermod -aG docker $USER

# Log out and back in, or run:
newgrp docker
```

### 3. Redis (handled by Docker Compose)

Redis runs in a container - no host installation needed.

## Quick Start

### 1. Clone and Configure

```bash
git clone https://github.com/YOUR_USERNAME/nomp-odo-pool.git
cd nomp-odo-pool

# Edit pool config with your wallet and RPC credentials
nano pool_configs/digibyte-odo.json
```

### 2. Update Configuration

Edit `pool_configs/digibyte-odo.json`:

```json
{
    "address": "YOUR_DGB_WALLET_ADDRESS",
    "daemons": [{
        "host": "host.docker.internal",
        "port": 14022,
        "user": "YOUR_RPC_USER",
        "password": "YOUR_RPC_PASSWORD"
    }]
}
```

### 3. Build and Run

```bash
docker-compose build
docker-compose up -d
```

### 4. Verify

```bash
# Check logs
docker-compose logs -f nomp

# You should see:
# [POOL] Connected to daemon...
# [POOL] Pool for digibyte-odo started...
```

## Connecting Miners

Point your Odocrypt-capable miner (Blackminer F1/F2, etc.) to:

| Setting | Value |
|---------|-------|
| **Pool URL** | `stratum+tcp://YOUR_SERVER_IP:3334` |
| **Username** | Your DGB wallet address |
| **Password** | `x` (anything) |

Example for Blackminer:
- Stratum URL: `stratum+tcp://192.168.1.100:3334`
- Worker: `dgb1qYOURWALLETADDRESS`
- Password: `x`

## Ports

| Port | Service |
|------|---------|
| 3334 | Stratum (miners connect here) |
| 8080 | Web interface |
| 17117 | CLI port (internal) |

## Configuration Files

### config.json (Portal Config)

Main NOMP configuration. Key settings:

```json
{
    "website": {
        "port": 8080,
        "stratumHost": "0.0.0.0"
    },
    "redis": {
        "host": "redis",
        "port": 6379
    }
}
```

### pool_configs/digibyte-odo.json (Pool Config)

Odocrypt-specific settings:

```json
{
    "enabled": true,
    "coin": "digibyte-odo.json",
    "address": "YOUR_WALLET",
    "ports": {
        "3334": {
            "diff": 0.5,
            "varDiff": {
                "minDiff": 0.1,
                "maxDiff": 16,
                "targetTime": 15,
                "retargetTime": 90,
                "variancePercent": 30
            }
        }
    }
}
```

### coins/digibyte-odo.json (Coin Definition)

Odocrypt algorithm parameters:

```json
{
    "name": "DigiByte",
    "symbol": "DGB",
    "algorithm": "odo",
    "shapechangeInterval": 864000
}
```

The `shapechangeInterval` (864000 seconds = 10 days) handles Odocrypt's algorithm rotation.

## Docker Architecture

```
┌─────────────────────────────────────────────────────┐
│                    Host Machine                      │
│  ┌─────────────────┐                                │
│  │    digibyted    │ ← RPC port 14022               │
│  └────────┬────────┘                                │
│           │                                          │
│  ┌────────┴─────────────────────────────────────┐   │
│  │            Docker Network                     │   │
│  │  ┌─────────────┐      ┌─────────────────┐    │   │
│  │  │    Redis    │◄────►│   NOMP Pool     │    │   │
│  │  │  (6379)     │      │  (3334, 8080)   │    │   │
│  │  └─────────────┘      └─────────────────┘    │   │
│  └──────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────┘
          ▲
          │ Stratum (port 3334)
          │
    ┌─────┴─────┐
    │  Miners   │
    │ (FPGA)    │
    └───────────┘
```

## Troubleshooting

### "Cannot connect to daemon"

1. Verify digibyted is running: `digibyte-cli getblockcount`
2. Check RPC config allows Docker IPs (`rpcallowip=172.16.0.0/12`)
3. Ensure `rpcbind=0.0.0.0` is set
4. Restart digibyted after config changes

### "Connection refused" from miner

1. Check firewall: `sudo ufw allow 3334`
2. Verify pool is running: `docker-compose ps`
3. Check logs: `docker-compose logs nomp`

### Build fails with Python/Node errors

This Docker setup specifically addresses these issues by using:
- Node.js 10 (compatible V8 API for bignum)
- Python 2.7 (required by old node-gyp)
- Debian Buster archived repos

If building from scratch, ensure you use the provided Dockerfile.

### View detailed logs

```bash
# Follow logs
docker-compose logs -f

# Just NOMP logs
docker-compose logs -f nomp

# Redis logs
docker-compose logs -f redis
```

## Managing the Pool

```bash
# Start
docker-compose up -d

# Stop
docker-compose down

# Restart
docker-compose restart

# Rebuild after changes
docker-compose down
docker-compose build --no-cache
docker-compose up -d

# View status
docker-compose ps
```

## Running Alongside Other Pools

This setup uses port 3334 for stratum, so it won't conflict with:
- ckpool (typically port 3333 for SHA256d)
- Other NOMP instances (configure different ports)

Both pools can share the same digibyted node.

## Technical Notes

### Why Node 10?

The `bignum` module (v0.13.0) uses V8 APIs that were removed in Node 12+:
- `ToInteger()`, `ToObject()`, `GetFunction()` without context argument
- These compile errors cannot be fixed without rewriting bignum

### Why Python 2.7?

The bundled node-gyp (v3.8.0) uses Python 2 syntax:
```python
print "%s.%s.%s" % sys.version_info[:3]  # Python 2
print("%s.%s.%s" % sys.version_info[:3])  # Python 3
```

### Why Archived Debian Repos?

Debian Buster reached EOL. The Dockerfile patches sources.list to use archive.debian.org.

## Credits

- Original [nomp-odo-pool](https://github.com/MadCatMining/nomp-odo-pool) by MadCatMining
- [NOMP](https://github.com/zone117x/node-open-mining-portal) by zone117x
- [odo-miner](https://github.com/MentalCollatz/odo-miner) for Odocrypt reference

## License

MIT License - See original NOMP license.

## Contributing

Issues and PRs welcome. This is a community resource for DGB Odocrypt miners.
