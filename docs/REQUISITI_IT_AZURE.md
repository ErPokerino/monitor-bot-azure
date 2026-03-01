# Requisiti IT per Deploy su Infrastruttura Azure Aziendale

Il presente documento descrive le risorse, i permessi e le configurazioni necessarie per effettuare il deploy dell'applicazione "Opportunity Radar" (Monitor Bot) su una sottoscrizione Azure aziendale.

L'applicazione è completamente containerizzata e definita tramite _Infrastructure as Code_ (Terraform).

---

## 1. Identità e Permessi (IAM)

Per eseguire l'infrastruttura e gestire le pipeline di CI/CD, l'IT deve fornire una **Service Principal** o una **Managed Identity** dedicata al sistema di CI/CD aziendale (es. Bitbucket Pipelines, GitHub Actions, Azure DevOps).

### Ruoli richiesti per la Service Principal (a livello di Resource Group o Sottoscrizione)
- **Contributor**: Per creare e gestire le risorse (Container Apps, PostgreSQL, Key Vault, Storage, VNet).
- **User Access Administrator** (o permessi equivalenti per le Managed Identity): Per poter creare e assegnare la _User-Assigned Managed Identity_ alle Container Apps. Questa identità necessita in particolare dei permessi:
  - `AcrPull` (su Azure Container Registry)
  - `Key Vault Secrets User` (su Azure Key Vault)

---

## 2. Architettura di Rete

L'applicazione richiede un ambiente di rete isolato per comunicare in sicurezza con il database. Devono essere predisposti:

- **Virtual Network (VNet)**: Una VNet dedicata o una preesistente con spazio di indirizzamento sufficiente.
- **Subnet 1 (Container Apps)**: Una subnet delegata (`Microsoft.App/environments`) per ospitare l'ambiente delle Azure Container Apps.
  - Almeno un prefisso `/23` è consigliato (minimo `/27` richiesto da Azure per ambienti Container App custom).
- **Subnet 2 (Database)**: Una subnet delegata (`Microsoft.DBforPostgreSQL/flexibleServers`) per ospitare l'istanza di PostgreSQL Flexible Server.
- **Private DNS Zone**: Una zona DNS privata collegata alla VNet (es. `<server-name>.private.postgres.database.azure.com`) per la risoluzione sicura dei nomi del database all'interno della rete, disabilitando l'accesso pubblico al database.

---

## 3. Risorse Data & Security

### 3.1 PostgreSQL Flexible Server
- **Versione**: 15 (consigliato)
- **SKU**: Da concordare in base al carico (es. `B_Standard_B1ms` per sviluppo, superiore per produzione).
- **Storage**: Minimo 32 GB.
- **Accesso**: `public_network_access_enabled = false` (Accesso solo tramite la VNet configurata).

### 3.2 Azure Key Vault
- Utilizzato per immagazzinare:
  - Password del Database (`db-password`)
  - Credenziali SMTP per invio email (`smtp-password`)
  - Chiave JSON del Service Account GCP (`gcp-sa-key`), necessaria per connettersi ai servizi AI di Google (Vertex).
- **Policy/RBAC**: La Service Principal di deploy deve avere permessi di scrittura per iniettare i secret, mentre le Container App (tramite Managed Identity) devono avere permessi di sola lettura.

### 3.3 Storage Account (Azure Files)
- Necessario per persistere la cache dell'applicazione e del job, garantendo continuità operativa e limitando i consumi API.
- Verrà creato un **File Share** che verrà montato direttamente nei container.

### 3.4 Azure Container Registry (ACR)
- Registro Docker privato per archiviare le immagini dell'applicazione costruite dalla pipeline.

---

## 4. Risorse Compute (Azure Container Apps)

Il carico di lavoro vero e proprio viene gestito tramite l'ecosistema serverless **Azure Container Apps (ACA)**. L'IT deve autorizzare la creazione di:

- **Container Apps Environment**: L'ambiente ospitante collegato alla Subnet 1 e che offre funzionalità di logging integrato (es. Azure Log Analytics Workspace).
- **Container App (Servizio Web)**: Il componente sempre attivo (API e UI). Dovrà avere l'Ingress abilitato (per esporre le porte web 80/443).
- **Container App Job (Pipeline Batch)**: Un job serverless schedulato tramite espressione Cron (es. `0 * * * *` per esecuzioni orarie). Si avvia, elabora le nuove opportunità e termina autonomamente.

---

## 5. Accesso verso l'Esterno (Egress) e Integrazione GCP

L'applicazione si collega a svariate API pubbliche per reperire le opportunità, nonché a servizi esterni:
- **Navigazione Web**: Il Container App Environment deve permettere la connessione in uscita verso internet.
- **Google Cloud Platform (GCP)**: L'applicazione interroga i modelli Google Gemini e utilizza i servizi di Grounding di Google Search.
  - Per fare ciò, il sistema ha bisogno del contenuto JSON di una chiave di un Service Account di GCP che abbia il ruolo `Vertex AI User`.
  - Questo file viene salvato come segreto su Azure Key Vault, prelevato dinamicamente, e valorizzato nella variabile di sistema `GOOGLE_APPLICATION_CREDENTIALS` durante il runtime del container.

---

## Checklist per il Team IT

1. [ ] Sottoscrizione e Resource Group forniti (o permessi per la loro creazione).
2. [ ] Service Principal creata e assegnazione del ruolo (Contributor + User Access Administrator o similari).
3. [ ] Indirizzamento IP approvato per la VNet e le 2 Subnet delegate.
4. [ ] Fornitura delle credenziali GCP (Service Account con ruolo Vertex AI User) da salvare in Key Vault.
5. [ ] Configurazione eventuale del sistema CI/CD aziendale (es. credenziali impostate nelle repository Bitbucket o simili).
