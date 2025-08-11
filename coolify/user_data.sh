#!/bin/bash
# user_data.sh - Coolify 자동 설치 스크립트
# 이 스크립트는 OCI 인스턴스가 처음 부팅될 때 자동으로 실행됩니다.

# ===== 1. 로그 설정 =====
# 모든 실행 내용을 로그 파일에 저장
exec > >(tee /var/log/user-data.log)
exec 2>&1
echo "Starting Coolify installation at $(date)"

# ===== 2. 시스템 업데이트 =====
# Ubuntu 패키지 최신 버전으로 업데이트
apt-get update
apt-get upgrade -y

# ===== 3. 필수 패키지 설치 =====
# Docker와 기타 필요한 도구들 설치
apt-get install -y \
    apt-transport-https \      # HTTPS를 통한 패키지 다운로드
    ca-certificates \          # SSL 인증서
    curl \                     # 파일 다운로드 도구
    gnupg \                    # GPG 키 관리
    lsb-release \              # Linux 배포판 정보
    software-properties-common \ # PPA 관리 도구
    ufw                        # 방화벽

# ===== 4. Docker 설치 =====
# Docker 공식 저장소 추가 및 설치
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# Docker 서비스 시작
systemctl start docker
systemctl enable docker

# Docker 서비스가 완전히 시작될 때까지 대기
echo "Waiting for Docker to start..."
for i in {1..30}; do
    if systemctl is-active --quiet docker; then
        echo "Docker is running"
        break
    fi
    echo "Waiting for Docker... ($i/30)"
    sleep 2
done

# ===== 5. 추가 볼륨 설정 (선택사항) =====
# Terraform에서 추가 디스크를 연결한 경우 자동 마운트
if [ -e /dev/oracleoci/oraclevdb ]; then
    echo "Additional volume detected, setting up..."
    
    # 파일시스템 생성
    mkfs.ext4 /dev/oracleoci/oraclevdb
    
    # 마운트 포인트 생성
    mkdir -p /data
    
    # 마운트
    mount /dev/oracleoci/oraclevdb /data
    
    # 재부팅 후에도 자동 마운트되도록 설정
    echo "/dev/oracleoci/oraclevdb /data ext4 defaults,nofail 0 2" >> /etc/fstab
    
    # Docker 데이터를 추가 볼륨으로 이동 (더 많은 공간 확보)
    systemctl stop docker
    mkdir -p /data/docker
    if [ -d /var/lib/docker ]; then
        mv /var/lib/docker/* /data/docker/ 2>/dev/null || true
    fi
    
    # Docker가 새 위치를 사용하도록 설정
    mkdir -p /etc/docker
    cat > /etc/docker/daemon.json <<EOF
{
    "data-root": "/data/docker",
    "log-driver": "json-file",
    "log-opts": {
        "max-size": "10m",
        "max-file": "3"
    }
}
EOF
    
    systemctl start docker
fi

# ===== 6. 방화벽 설정 =====
# 필요한 포트만 열어두기
ufw --force enable
ufw allow 22/tcp    # SSH
ufw allow 80/tcp    # HTTP
ufw allow 443/tcp   # HTTPS
ufw allow 8000/tcp  # Coolify UI
ufw allow 6001/tcp  # Coolify WebSocket
ufw allow 2377/tcp  # Docker Swarm (선택사항)
ufw reload

# ===== 7. Swap 메모리 설정 =====
# RAM이 부족할 때를 대비한 가상 메모리
if [ ! -f /swapfile ]; then
    echo "Creating swap file..."
    fallocate -l 4G /swapfile
    chmod 600 /swapfile
    mkswap /swapfile
    swapon /swapfile
    echo "/swapfile none swap sw 0 0" >> /etc/fstab
fi

# ===== 8. Coolify 설치 =====
# Coolify 공식 설치 스크립트 실행
echo "Installing Coolify..."
curl -fsSL https://cdn.coollabs.io/coolify/install.sh | bash

# ===== 9. 설치 확인 =====
if [ $? -eq 0 ]; then
    echo "Coolify installation completed successfully at $(date)"
    
    # 30초 대기 (서비스 시작 시간)
    sleep 30
    
    # 실행 중인 컨테이너 확인
    docker ps
    
    # 설치 정보 출력
    echo "==========================================="
    echo "Coolify has been installed successfully!"
    echo "Access Coolify at: http://$(curl -s ifconfig.me):8000"
    echo "==========================================="
else
    echo "Coolify installation failed at $(date)"
fi

# ===== 10. 시스템 정보 로그 =====
echo "System Information:"
echo "CPU: $(nproc) cores"
echo "Memory: $(free -h | grep Mem | awk '{print $2}')"
echo "Disk: $(df -h / | tail -1 | awk '{print $2}')"

# Docker 설치 확인 후 버전 출력
if command -v docker &> /dev/null; then
    echo "Docker version: $(docker --version)"
else
    echo "Docker is not installed or not available yet"
fi

# 완료
echo "User data script completed at $(date)"

# ===== 선택사항: 추가 설정 =====
# 필요한 경우 아래 주석을 해제하여 사용

# 1. 자동 업데이트 설정
# cat > /etc/apt/apt.conf.d/50unattended-upgrades <<EOF
# Unattended-Upgrade::Allowed-Origins {
#     "$${distro_id}:$${distro_codename}-security";
# };
# Unattended-Upgrade::AutoFixInterruptedDpkg "true";
# Unattended-Upgrade::MinimalSteps "true";
# EOF

# 2. 시간대 설정 (한국)
timedatectl set-timezone Asia/Seoul

# 3. 모니터링 에이전트 설치
# wget https://example.com/monitoring-agent.sh
# bash monitoring-agent.sh

# 4. 백업 스크립트 설정
# cat > /usr/local/bin/backup-coolify.sh <<'EOF'
# #!/bin/bash
# # Coolify 백업 스크립트
# BACKUP_DIR="/data/backups"
# mkdir -p $BACKUP_DIR
# docker exec coolify-db pg_dump -U coolify > $BACKUP_DIR/coolify-$(date +%Y%m%d).sql
# find $BACKUP_DIR -name "*.sql" -mtime +7 -delete
# EOF
# chmod +x /usr/local/bin/backup-coolify.sh
# echo "0 2 * * * /usr/local/bin/backup-coolify.sh" | crontab -