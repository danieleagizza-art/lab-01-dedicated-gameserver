# 📘 Runbook Operativo: Dedicated Game Server (Valheim on AWS)

Questo documento descrive le procedure standard per il **provisioning**, la **verifica operativa**, il **troubleshooting** e il **teardown** (spegnimento) dell'infrastruttura definita in [`../terraform/main.tf`](../terraform/main.tf).

---

## 1. Prerequisiti

### 1.1 Account AWS e Sicurezza IAM

> ⚠️ **Nota di sicurezza:** Non utilizzare mai l'account **Root** per eseguire Terraform o configurare la CLI locale. Crea sempre un utente IAM dedicato con permessi limitati.

1. **Verifica o creazione dell'Account AWS:**
   * **Account esistente:** Verifica di avere accesso alla Console AWS e che il metodo di fatturazione (*Billing*) sia attivo.
   * **Nuovo account:** Registrati sul portale [AWS](https://amazon.com) (sono richiesti email, numero di telefono e una carta per la verifica).
2. **Creazione dell'Utente IAM:**
   * Accedi alla Console AWS e cerca il servizio **IAM** nella barra superiore.
   * Nel menu laterale, seleziona **Utenti** (*Users*) > **Crea utente** (*Create user*) e assegna un nome descrittivo (es. `terraform-valheim`).
   * Nella sezione **Imposta autorizzazioni**, seleziona *Collega direttamente le policy* (*Attach policies directly*) e assegna i permessi necessari per gestire **EC2** e **IAM** (es. `AmazonEC2FullAccess` e `IAMFullAccess`, oppure una policy custom con privilegio minimo).
3. **Generazione delle Chiavi di Accesso (per AWS CLI):**
   * Apri la scheda dell'utente appena creato > **Credenziali di sicurezza** (*Security credentials*) > **Crea chiave di accesso** (*Create access key* > caso d'uso *Command Line Interface (CLI)*).
   * Salva immediatamente **Access Key ID** e **Secret Access Key** da utilizzare successivamente nel comando `aws configure` *(la chiave segreta non sarà più visibile dopo la chiusura di questa schermata)*.

### 1.2 Prerequisiti Locali

Prima di eseguire qualsiasi operazione, verificare che sulla postazione siano configurati:

* **Terraform CLI** (`>= 1.5.0`)
* **AWS CLI v2** configurata con le credenziali IAM generate al punto precedente:
  ```bash
  aws sts get-caller-identity
  ```
* **Regione Target:** Tutte le risorse vengono distribuite nella regione **`eu-west-1` (Irlanda)** come dichiarato nel blocco `provider "aws"`.

---

## 2. Procedura di Provisioning (Accensione Server)

1. **Posizionarsi nella directory Terraform:**
   ```bash
   cd terraform
   ```

2. **Inizializzare i provider e validare la sintassi:**
   ```bash
   terraform init
   terraform fmt -check
   terraform validate
   ```

3. **Verificare il piano di esecuzione (Dry-Run):**
   ```bash
   terraform plan
   ```
   *Risultato atteso:* `Plan: 5 to add, 0 to change, 0 to destroy.`

4. **Applicare l'infrastruttura su AWS:**
   ```bash
   terraform apply -auto-approve
   ```
   *Tempo stimato:* ~45 secondi. Al termine, annotare il valore stampato in output (`server_public_ip`).

---

## 3. Connessione Lato Giocatori

Dopo il `terraform apply`, attendere **circa 2 minuti** affinché lo script `user_data` completi l'installazione di Docker, il download dei binari tramite SteamCMD e la generazione della mappa.

1. Avviare il client di gioco **Valheim**.
2. Selezionare **Join Game** -> **Add Server**.
3. Inserire `<server_public_ip>:2456` (es. `54.170.239.9:2456`).
4. Inserire la password configurata nello script di avvio (`LabPass2026!`).

---

## 4. Verifica Sistemistica & Troubleshooting (Zero-SSH)

L'istanza **non espone la porta `22/TCP`**. Ogni operazione di amministrazione o diagnostica avviene tramite **AWS Systems Manager (Session Manager)**.

### Accesso alla Shell Linux
1. Aprire la Console Web AWS e selezionare in alto a destra la regione **`Europa (Irlanda) eu-west-1`**.
2. Navigare su **EC2** -> **Istanze** -> selezionare `Valheim-Dedicated-Lab`.
3. Cliccare su **Connetti** -> scheda **Gestione sessione SSM** -> **Connetti**.

### Comandi di Diagnostica nel Container
Nel terminale browser appena aperto, eseguire:

```bash
# Verifica che il container sia in stato "Up"
sudo docker ps

# Controlla i log di avvio e l'apertura della lobby Steam
sudo docker logs --tail 30 valheim-server
```
*Indicatori di corretto funzionamento nei log:* `Registering lobby`, `Opened Steam server`, `Loading: Done`.

### Risoluzione Problemi Comuni
* **L'istanza non compare nella Console EC2:** Verificare che in alto a destra nella Console AWS sia selezionata la regione **`eu-west-1` (Irlanda)** e non `eu-south-1` (Milano).
* **Il pulsante "Connetti" in Session Manager è disabilitato:** Attendere altri 60 secondi dal primo avvio affinché l'agente SSM completi la registrazione con IAM.

---

## 5. Procedura di Teardown (Spegnimento & Controllo Costi)

Poiché l'ambiente è effimero e fatturato al secondo, eseguire **sempre** la distruzione al termine della sessione di gioco o di test.

1. **Abbattere tutte le risorse AWS da Git Bash:**
   ```bash
   cd terraform
   terraform destroy -auto-approve
   ```
   *Risultato atteso:* `Destroy complete! Resources: 5 destroyed.`

2. **Verifica FinOps post-distruzione:**
   ```bash
   terraform state list
   ```
   *Risultato atteso:* Nessun output (stato vuoto, zero risorse attive).

> ⚠️ **Nota sulla Persistenza Dati:** L'esecuzione di `terraform destroy` elimina anche il volume EBS `gp3` da 20 GB contenente la cartella `/opt/valheim-data`. I salvataggi locali del mondo di gioco vanno esportati prima del teardown (o sincronizzati su S3 nelle versioni future).
