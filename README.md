# 🎮 Lab 01: Hardened Dedicated Game Server on AWS

![Terraform](https://shields.io/badge/Terraform-%3E%3D1.5.0-7B42BC?logo=terraform&logoColor=white)
![AWS](https://shields.io/badge/AWS-eu--west--1-FF9900?logo=amazon-aws&logoColor=white)
![Docker](https://shields.io/badge/Docker-Valheim_Server-2496ED?logo=docker&logoColor=white)
![Security](https://shields.io/badge/Security-Zero--SSH-2EA44F)

> **Infrastructure as Code (IaC)** blueprint per il provisioning *on-demand* di un server multiplayer dedicato (**Valheim**) su AWS EC2, progettato secondo principi di **Zero-SSH Security**, **Immutable Infrastructure** e **FinOps**.

---

## 📐 Architettura

```mermaid
flowchart LR
    subgraph Admin["👤 Cloud / SysAdmin"]
        CLI["Git Bash + Terraform"]
        WEB["AWS Console Browser"]
    end

    subgraph Players["🎮 Giocatori"]
        CLIENT["Valheim Client"]
    end

    subgraph AWS["☁️ AWS Cloud (eu-west-1)"]
        IAM["IAM Role (SSM)"]
        SG["Security Group<br/>(2456-2457/UDP only)"]
        
        subgraph EC2["EC2 Ubuntu 24.04 (gp3 Encrypted)"]
            SSM["SSM Agent"]
            DOCKER["Docker (Valheim)"]
        end
    end

    CLI -- "Provisioning (IaC)" --> AWS
    WEB <-- "Tunnel Criptato (Zero-SSH)" --> SSM
    IAM -. "Autorizza" .-> EC2
    CLIENT <-- "Traffico Gioco (UDP)" --> SG
    SG --> DOCKER
```

---

## 🛡️ Scelte Architetturali & Sicurezza
* **Zero-SSH Attack Surface:** Porta `22/TCP` chiusa; amministrazione via **AWS Systems Manager (Session Manager)**.
* **Least Privilege Network:** Security Group limitato alle sole porte `2456-2457/UDP`.
* **Encryption at Rest:** Volume EBS `gp3` cifrato nativamente.
* **Immutable Bootstrap:** Provisioning automatico via `user_data` e container Docker.

---

## 📁 Struttura & Documentazione
* [`terraform/main.tf`](terraform/main.tf) — Codice dichiarativo dell'infrastruttura AWS.
* [`docs/runbook.md`](docs/runbook.md) — **Guida operativa completa** (deploy, verifica SSM e teardown).

---

## 💰 Analisi Costi (FinOps)

| Risorsa AWS (`eu-west-1`) | Specifiche | Costo Orario | Sessione Tipo (3h) |
| :--- | :--- | :---: | :---: |
| **EC2 (`t3.medium`)** | 2 vCPU, 4 GB RAM | ~0,045 € | ~0,135 € |
| **EBS (`gp3`)** | 20 GB Cifrato | ~0,002 € | ~0,006 € |
| **TOTALE** | — | **~0,047 €/h** | **~0,14 €** |
