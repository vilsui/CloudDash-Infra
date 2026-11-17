# CloudDash-Infra
CloudDash - Serverless 3-Tier AWS Infrastructure

Tämä projekti on Terraformilla toteutettu moderni, palvelimeton (serverless) 3-tasoarkkitehtuuri (3-tier architecture) AWS-pilveen. Kaikki infrastruktuuri on määritelty koodina (Infrastructure as Code, IaC), eikä mitään resursseja luoda manuaalisesti AWS-konsolista.

Projekti esittelee, miten turvallinen, skaalautuva ja kustannustehokas web-sovellus rakennetaan AWS:n parhaita käytäntöjä noudattaen.

## 📐 Arkkitehtuuri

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

Miten tämä pystytetään (Käyttöohjeet)

Esivaatimukset:
- Terraform asennettuna.
- AWS CLI asennettuna ja konfiguroituna (aws configure), mieluiten omalla rajatulla IAM-käyttäjällä (esim. terraform-admin).

1. Kloonaa repositorio ja siirry kansioon:

   Bash
   git clone <repositorion-url>
   cd clouddash-infra

3. Alusta Terraform ja lataa tarvittavat lisäosat:

  Bash
  terraform init -upgrade

4. Tarkista tulevat muutokset (Plan):

  Bash
  terraform plan

5. Pystytä infrastruktuuri (Apply):

  Bash
  terraform apply
  Vastaa kysymykseen: yes

6. Testaa sivustoa:

  Kun komento on valmis, Terraform tulostaa ruudulle kaksi tärkeää osoitetta (Outputs):
  cloudfront_url: Tästä osoitteesta löydät julkisen testisivun.
  api_url: Tämä on backendin rajapinnan osoite (API Gateway).

  Huom: Kun pystytät infran ensimmäistä kertaa, sinun tulee päivittää api_url paikalliseen index.html -tiedostoosi, jotta frontend osaa keskustella oikean backendin kanssa,    ja ajaa terraform apply uudelleen.

Resurssien tuhoaminen (Clean Up)
Koska kyseessä on harjoitusprojekti, on tärkeää tuhota resurssit, jottei AWS-laskua kerry:

  Bash
  terraform destroy
  Vastaa kysymykseen yes. Terraform poistaa kaikki luomansa AWS-resurssit turvallisesti.
  
