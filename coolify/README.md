# Coolify on Oracle Cloud Infrastructure (OCI)

[![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)](https://www.terraform.io/)
[![OCI](https://img.shields.io/badge/Oracle%20Cloud-F80000?style=for-the-badge&logo=oracle&logoColor=white)](https://www.oracle.com/cloud/)
[![Coolify](https://img.shields.io/badge/Coolify-0052CC?style=for-the-badge&logo=docker&logoColor=white)](https://coolify.io/)

## 🚀 프로젝트 개요

이 프로젝트는 **Terraform**을 사용하여 **Oracle Cloud Infrastructure (OCI)**에 **Coolify** 서버를 완전 자동화된 방식으로 배포합니다. Coolify는 Heroku, Netlify, Vercel의 오픈소스 대안으로, 자체 호스팅 PaaS(Platform as a Service) 솔루션입니다.

### 주요 특징
- ✅ **비용 효율적**: OCI Always Free 티어 활용 (무료 운영 가능)
- ✅ **완전 자동화**: Terraform으로 모든 인프라 구성 자동화
- ✅ **고가용성**: Reserved IP로 서버 재시작 시에도 동일한 IP 유지
- ✅ **이중 DNS 지원**: OCI DNS와 Cloudflare DNS 모두 지원
- ✅ **보안 강화**: 필요한 포트만 개방, VCN 격리
- ✅ **확장 가능**: 추가 스토리지 및 유연한 인스턴스 사양

## 🏗️ 아키텍처

```mermaid
graph TB
    subgraph "Internet"
        User[사용자]
        CF[Cloudflare DNS]
    end
    
    subgraph "OCI Region"
        subgraph "VCN (10.0.0.0/16)"
            IGW[Internet Gateway]
            
            subgraph "Public Subnet (10.0.1.0/24)"
                SL[Security List]
                RT[Route Table]
                
                subgraph "Compute Instance"
                    CI[Coolify Server<br/>Ubuntu 22.04<br/>2 OCPU / 12GB RAM]
                    BV[Boot Volume]
                    DV[Data Volume<br/>100GB]
                end
                
                RIP[Reserved Public IP]
            end
        end
        
        DNS[OCI DNS Zone<br/>옵션]
    end
    
    User -->|HTTPS/443| CF
    User -->|HTTP/80| CF
    CF -->|DNS 조회| RIP
    User -->|직접 접속| RIP
    RIP --> IGW
    IGW --> RT
    RT --> SL
    SL --> CI
    CI --- BV
    CI --- DV
    
    DNS -.->|대체 DNS| RIP
```

## 📁 프로젝트 구조

```
coolify/
│
├── main.tf              # Terraform 기본 설정 및 프로바이더 요구사항
├── provider.tf          # OCI & Cloudflare 프로바이더 구성
├── variables.tf         # 입력 변수 정의
├── outputs.tf           # 출력값 정의 (IP, URL 등)
│
├── compute.tf           # 컴퓨트 인스턴스 및 고정 IP
├── network.tf           # VCN, 서브넷, 게이트웨이
├── security.tf          # 보안 리스트 및 규칙
├── storage.tf           # 추가 데이터 볼륨
│
├── dns.tf              # OCI DNS 구성
├── dns-provider.tf     # Cloudflare DNS 구성
│
├── user_data.sh        # 인스턴스 초기화 스크립트
├── terraform.tfvars    # 변수 값 설정 (민감 정보)
└── README.md           # 이 문서
```

### 파일 간 연결 관계

```mermaid
graph LR
    main[main.tf<br/>진입점] --> provider[provider.tf<br/>프로바이더 설정]
    main --> variables[variables.tf<br/>변수 정의]
    
    provider --> compute[compute.tf<br/>인스턴스]
    provider --> network[network.tf<br/>네트워크]
    
    compute --> network
    compute --> security[security.tf<br/>보안]
    compute --> storage[storage.tf<br/>스토리지]
    compute --> userdata[user_data.sh<br/>초기화]
    
    network --> security
    
    compute --> dns1[dns.tf<br/>OCI DNS]
    compute --> dns2[dns-provider.tf<br/>Cloudflare]
    
    variables --> tfvars[terraform.tfvars<br/>변수 값]
    
    compute --> outputs[outputs.tf<br/>출력]
    dns1 --> outputs
    dns2 --> outputs
    
    style main fill:#f9f,stroke:#333,stroke-width:4px
    style tfvars fill:#faa,stroke:#333,stroke-width:2px
```

## 🚦 Getting Started

### 사전 요구사항

1. **OCI 계정**
   - [OCI 무료 계정 생성](https://www.oracle.com/cloud/free/)
   - Tenancy OCID 확보
   - Compartment OCID 확보

2. **OCI CLI 설정**
   ```bash
   # OCI CLI 설치
   brew install oci-cli  # macOS
   # 또는
   pip install oci-cli   # Python

   # OCI 설정
   oci setup config
   ```

3. **Terraform 설치**
   ```bash
   # Terraform 설치
   brew install terraform  # macOS
   # 또는 https://www.terraform.io/downloads 에서 다운로드
   
   # 버전 확인 (1.0 이상 권장)
   terraform version
   ```

4. **SSH 키 생성**
   ```bash
   # SSH 키 쌍 생성
   ssh-keygen -t rsa -b 4096 -f ~/.ssh/coolify_oci
   
   # 공개 키 확인
   cat ~/.ssh/coolify_oci.pub
   ```

5. **Cloudflare 설정** (선택사항)
   - Cloudflare 계정 생성
   - 도메인 추가
   - API Token 생성 (Zone:Read, Zone:Edit 권한)
   - Zone ID 확인

### 초기 설정

1. **레포지토리 클론**
   ```bash
   git clone <repository-url>
   cd terra/coolify
   ```

2. **terraform.tfvars 파일 생성**
   ```hcl
   # terraform.tfvars
   compartment_id = "ocid1.compartment.oc1..xxxxx"
   ssh_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQC..."
   region = "ap-chuncheon-1"
   
   # DNS 설정 (선택사항)
   dns_zone_name = "example.com"
   dns_subdomain = "coolify"
   create_dns_zone = false  # 기존 존 사용 시 false
   
   # Cloudflare 설정 (선택사항)
   cloudflare_api_token = "your-cloudflare-api-token"
   cloudflare_zone_id = "your-cloudflare-zone-id"
   ```

3. **Terraform 초기화**
   ```bash
   terraform init
   ```

## 🚀 배포 가이드

### 1단계: 계획 검토
```bash
# 배포 계획 확인
terraform plan

# 상세 계획 저장
terraform plan -out=tfplan
```

### 2단계: 인프라 배포
```bash
# 인프라 생성
terraform apply

# 또는 저장된 계획 사용
terraform apply tfplan
```

### 3단계: 배포 확인
```bash
# 출력값 확인
terraform output

# SSH 접속
ssh -i ~/.ssh/coolify_oci ubuntu@<public-ip>

# Coolify 상태 확인
sudo docker ps
sudo systemctl status coolify
```

### 4단계: Coolify 초기 설정
1. 브라우저에서 `http://<public-ip>:8000` 접속
2. 관리자 계정 생성
3. 초기 설정 완료

## 🔧 운영 관리

### 인프라 업데이트
```bash
# 변경사항 확인
terraform plan

# 변경사항 적용
terraform apply
```

### 인프라 삭제
```bash
# 리소스 삭제 (주의!)
terraform destroy

# 특정 리소스만 삭제
terraform destroy -target=resource_type.resource_name
```

### 백업 및 복구
```bash
# Terraform 상태 백업
terraform state pull > terraform.tfstate.backup

# 데이터 볼륨 백업 (인스턴스 내)
sudo tar -czf /backup/coolify-data.tar.gz /data/
```

### 모니터링
- **OCI Console**: 인스턴스 메트릭 확인
- **Coolify Dashboard**: 애플리케이션 상태 모니터링
- **로그 확인**:
  ```bash
  # Coolify 로그
  sudo docker logs coolify
  
  # 시스템 로그
  sudo journalctl -u coolify -f
  ```

## 🔒 보안 고려사항

### 현재 보안 설정
- ✅ VCN 격리된 네트워크
- ✅ 필수 포트만 개방
- ✅ Docker Swarm 포트는 내부 통신만 허용
- ✅ Reserved IP로 IP 고정

### 권장 보안 강화
1. **SSH 접근 제한**
   ```hcl
   # security.tf 수정 - 특정 IP만 허용
   source = "your.ip.address/32"  # 0.0.0.0/0 대신
   ```

2. **HTTPS 인증서 설정**
   - Let's Encrypt 자동 인증서 설정
   - Cloudflare SSL/TLS 활성화

3. **백업 정책**
   - OCI 자동 백업 정책 설정
   - 정기적인 데이터 볼륨 스냅샷

4. **모니터링 및 알림**
   - OCI Monitoring 설정
   - 임계값 알림 구성

## 🐛 트러블슈팅

### 일반적인 문제 해결

#### 1. Terraform 초기화 실패
```bash
# 프로바이더 재다운로드
terraform init -upgrade

# 캐시 정리
rm -rf .terraform
terraform init
```

#### 2. 인스턴스 생성 실패
- **원인**: Always Free 리소스 한계
- **해결**: 
  - 다른 리전 시도
  - 기존 리소스 정리
  - shape 변경 고려

#### 3. SSH 접속 불가
```bash
# 보안 리스트 확인
terraform state show oci_core_security_list.coolify_sl

# SSH 키 권한 확인
chmod 600 ~/.ssh/coolify_oci
```

#### 4. Coolify UI 접속 불가
- 포트 8000 보안 규칙 확인
- 인스턴스 방화벽 확인:
  ```bash
  sudo ufw status
  sudo ufw allow 8000
  ```

#### 5. DNS 설정 문제
- Cloudflare: Proxy 상태 확인 (비활성화 필요)
- OCI DNS: 네임서버 위임 확인
- TTL 대기 (5분)

### 로그 위치
- **Coolify 로그**: `/var/log/coolify/`
- **Docker 로그**: `docker logs <container-id>`
- **시스템 로그**: `/var/log/syslog`
- **User Data 스크립트**: `/var/log/cloud-init-output.log`

## 📚 추가 리소스

- [Coolify 공식 문서](https://coolify.io/docs)
- [OCI Terraform Provider 문서](https://registry.terraform.io/providers/oracle/oci/latest/docs)
- [Cloudflare Terraform Provider 문서](https://registry.terraform.io/providers/cloudflare/cloudflare/latest/docs)
- [OCI Always Free 리소스](https://www.oracle.com/cloud/free/)

## 🤝 기여하기

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📄 라이선스

이 프로젝트는 MIT 라이선스를 따릅니다.

## 🙋‍♂️ 지원

문제가 발생하거나 질문이 있으시면:
- GitHub Issues 생성
- 디스코드 커뮤니티 참여
- 이메일: support@example.com

---

**주의**: 이 프로젝트를 프로덕션 환경에서 사용하기 전에 보안 설정을 반드시 검토하고 강화하세요.