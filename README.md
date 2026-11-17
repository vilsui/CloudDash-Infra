CloudDash — Deploy a Serverless 3-Tier Web App on AWS
Project brief — Automate a complete 3-tier architecture with Terraform. No console clicks.

Skenaario (Scenario)
Pieni startup CloudDash aloitti yksinkertaisella staattisella React/HTML-sivustolla. Nyt he tarvitsevat dynaamista dataa ja kävijälaskurin, joten he haluavat laajentaa infrastruktuurinsa täydeksi 3-tasoarkkitehtuuriksi (3-tier architecture). Sen sijaan, että mikään klikattaisiin käsin AWS-konsolista, koko pino – frontend, serverless-backend ja tietokanta – määritellään infrastruktuurina koodina (IaC) Terraformilla ja otetaan käyttöön automatisoidusti.

📐 Arkkitehtuuri (High-level architecture)
CloudFront jakelee staattisen käyttöliittymän S3-ämpäristä. Selain tekee asynkronisia API-kutsuja API Gatewaylle, joka herättää AWS Lambdan suorittamaan liiketoimintalogiikan. Lambda hakee ja tallentaa dataa DynamoDB-tietokannasta, noudattaen tiukinta mahdollista (least-privilege) IAM-käyttöoikeusmallia.

Alla oleva kaavio kuvastaa projektin rakennetta:

```mermaid
flowchart LR
  User["👤 Käyttäjä (Selain)"] -- HTTPS --> CF["CloudFront"]
  User -- Async Fetch (JSON) --> API["API Gateway"]

  subgraph tier1 ["1. Esityskerros"]
    CF -- OAC-luku --> S3["S3 Bucket (HTML/CSS/JS)"]
  end

  subgraph tier2 ["2. Logiikkakerros"]
    API -- Herättää --> Lambda["AWS Lambda (Node.js)"]
  end

  subgraph tier3 ["3. Datakerros"]
    Lambda -- Lukee ja kirjoittaa --> DDB[("DynamoDB (Kävijälaskuri)")]
  end

  %% Tyylittelyt
  classDef frontend fill:#e05a00,color:#fff,stroke:#c54d00;
  classDef backend fill:#4CAF50,color:#fff,stroke:#388E3C;
  classDef database fill:#2196F3,color:#fff,stroke:#1976D2;
  
  class S3,CF frontend; class API,Lambda backend; class DDB database;
```


_________________________________________________________________________________________________________________________

Mitä tässä tehtiin (Teknologiapino)
Projekti on jaettu kolmeen erilliseen kerrokseen:

Esityskerros (Frontend):

AWS S3: Toimii staattisten tiedostojen (HTML) säilytyspaikkana.

Amazon CloudFront (CDN): Jakaa sivuston nopeasti maailmanlaajuisesti.

Tietoturva: S3-ämpäri on täysin yksityinen. Siihen pääsee käsiksi ainoastaan CloudFrontin kautta hyödyntäen Origin Access Control (OAC) -mekanismia ja tiukkaa Bucket Policyä.
_________________________________________________________________________________________________________________________

Logiikkakerros (Backend):

Amazon API Gateway: Toimii HTTP-rajapintana (ulko-ovena) internetin ja taustajärjestelmän välillä. Sisältää CORS-määritykset.

AWS Lambda: Node.js-pohjainen funktio, joka sisältää liiketoimintalogiikan. Se käynnistyy vain tarvittaessa (serverless) ja kommunikoi tietokannan kanssa.
_________________________________________________________________________________________________________________________

Datakerros (Database):

Amazon DynamoDB: NoSQL-tietokanta, joka toimii "Pay-Per-Request" -laskutusmallilla. Taulu tallentaa sivuston kävijälaskurin arvon.

Tietoturva: Lambda-funktiolla on tarkasti rajattu IAM-rooli (Least Privilege), joka sallii sen muokata vain ja ainoastaan tätä kyseistä DynamoDB-taulua.
_________________________________________________________________________________________________________________________

<img width="1056" height="814" alt="image" src="https://github.com/user-attachments/assets/88a8941e-d9ad-4ad4-b99a-8dc26683e057" />

<img width="824" height="258" alt="Näyttökuva 2026-11-17 kello 17 47 07" src="https://github.com/user-attachments/assets/aaf029cc-6fb2-4035-9fc8-1d0189baaf5e" />

🛤️ Vaiheittainen opas (Step-by-Step Guide)
Esityskerros (Frontend):
Luo S3-ämpäri ja CloudFront-jakelu. Käytä Origin Access Control (OAC) -mekanismia ja Bucket Policyä estämään suora pääsy S3-ämpäriin internetistä.

Logiikkakerros (Backend):
Pakkaa Node.js-koodi .zip-tiedostoksi ja luo AWS Lambda -funktio. Pystytä eteen API Gateway (HTTP API), johon konfiguroidaan CORS-säännöt siten, että frontendisi saa kutsua sitä.

Datakerros (Database):
Luo DynamoDB-taulu "Pay-Per-Request" -laskutuksella (laskutetaan vain käytöstä). Määritä tauluun Partition Key (esim. id).

Turvallisuus (IAM):
Sido osat yhteen tiukoilla luvilla. Salli API Gatewayn herättää (Invoke) Lambda. Anna Lambdalle IAM-käytäntö, joka sallii GetItem ja UpdateItem -toiminnot vain juuri luotuun DynamoDB-tauluun.

Yhdistäminen (Cache Busting):
Päivitä frontendin koodi kutsumaan fetch() -komennolla API Gatewayn osoitetta. Ohita CloudFrontin välimuisti nimeämällä HTML-tiedosto uudelleen (esim. app.html) Terraform-koodissa (Cache Busting).

Asennus (Apply It):terraform init ➡️ terraform plan ➡️ terraform apply.

🎯 Oppimistavoitteet (Learning Outcomes)
Tämän projektin suorittamalla ymmärrät syvällisesti:

✅ Miten puhdas 3-tasoarkkitehtuuri (Frontend, Backend, Database) rakennetaan pilveen.
✅ Serverless-konseptin voiman (S3, API Gateway, Lambda, DynamoDB – ei yhtäkään hallittavaa virtuaalikonepalvelinta).
✅ OAC:n (Origin Access Control) ja CORS-säätöjen (Cross-Origin Resource Sharing) merkityksen ja toteutuksen.
✅ IAM-roolien "Least Privilege" -periaatteen käytännössä.
✅ Terraformin edistyneemmän käytön koodin paketoimisessa (.zip) ja tiedostojen sisällön hallinnassa.

Muistutuksia:

Ei konsoliklikkauksia (No Console UI) — kaikki on oltava Terraform-koodissa.
Älä koskaan vie AWS-tunnuksia koodiin.
Muista ajaa lopuksi terraform destroy, jotta vältät yllätyskulut.
  
