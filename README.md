🚀 CloudDash — Serverless 3-Tier Web App on AWS
Täysin automatisoitu, palvelimeton 3-kerrosarkkitehtuuri Terraformilla – ilman ainuttakaan konsoliklikkausta.

📖 Tausta ja tavoite (Skenaario)
Pieni startup CloudDash aloitti yksinkertaisella 1-kerroksisella staattisella verkkosivustolla. Staattinen sivu pystyy kuitenkin vain näyttämään kiinteää sisältöä: se ei muista käyttäjiä, ei tallenna tietoa eikä tarjoa turvallista paikkaa sovelluslogiikalle.

Liiketoiminnan kasvaessa sivustolle tarvittiin dynaamista dataa ja reaaliaikainen kävijälaskuri. Infrastruktuuri laajennettiin nykyaikaiseksi 3-kerrosarkkitehtuuriksi (3-tier architecture), joka skaalautuu automaattisesti ilman ylläpidettäviä virtuaalipalvelimia. Koko kokonaisuus – frontend, serverless-backend, tietokanta ja tietoturvasäännöt – on määritelty infrastruktuurina koodina (IaC) Terraformilla, jolloin ympäristö voidaan pystyttää tyhjästä ja purkaa puhtaasti yhdellä komennolla.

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

📐 Arkkitehtuuri ja pyynnön kulku
Arkkitehtuurissa jokainen kerros on eristetty omaksi kokonaisuudekseen, ja kerrokset kommunikoivat vain tarkasti rajattujen rajapintojen kautta. Käyttäjän selain ei koskaan pääse suoraan käsiksi S3-ämpäriin tai tietokantaan.

(Lisää tähän arkkitehtuurikaaviosi: Näyttökuva 2026-11-17 kello 17 47 07)

Mitä tapahtuu, kun käyttäjä vierailee sivulla ja klikkaa nappia?

Sivun lataus: Selain yhdistää salatulla HTTPS-yhteydellä Amazon CloudFront -jakeluverkostoon.

Sisällön haku: CloudFront hakee käyttöliittymän yksityisestä AWS S3 -ämpäristä kryptografisesti allekirjoitetulla OAC-tunnistautumisella.

API-kutsu: Käyttäjän painaessa painiketta selain lähettää asynkronisen fetch()-kutsun Amazon API Gateway -rajapintaan (CORS-sallittu).

Sovelluslogiikka: API Gateway herättää palvelimettoman AWS Lambda -funktion (Node.js), joka suorittaa taustalogiikan.

Tietokantapäivitys: Lambda kasvattaa kävijälaskuria atomisesti Amazon DynamoDB -tietokannassa rajatun IAM-roolin avulla ja palauttaa päivitetyn kävijämäärän sekä aikaleiman takaisin käyttäjän ruudulle.

<img width="919" height="681" alt="image" src="https://github.com/user-attachments/assets/736cc693-dc16-462a-8aba-d0a76d9a099d" />

_________________________________________________________________________________________________________________________

🔒 Tietoturva läpi koko pinon:

Ei kiinteitä salasanoja koodissa: Lambda tunnistautuu DynamoDB:hen IAM-roolilla, jolle AWS myöntää väliaikaiset kulkuluvat ajon aikana.

Vähimpien oikeuksien periaate (Least Privilege): Lambdalla on lupa tehdä vain rajatut luku- ja päivitysoperaatiot (GetItem, PutItem, UpdateItem) vain tähän yhteen tietokantatauluun – esimerkiksi taulun poisto on estetty.

Salattu liikenne: Kaikki suojaamattomat HTTP-pyynnöt ohjataan automaattisesti HTTPS:ään.
_________________________________________________________________________________________________________________________

⚙️ Automatisoitu toteutus (Terraform IaC)
Koko 3-kerrosarkkitehtuuri rakentuu toistettavasti Terraform-koodista seuraavien osien kautta:

Esityskerros ja pääsynhallinta: Terraform luo yksityisen S3-ämpärin, CloudFront-jakelun, OAC-tunnistautumisen sekä S3 Bucket Policyn, joka estää kaiken suoran liikenteen internetistä.

Backend ja koodin paketointi: archive_file-datalähde pakkaa Node.js-koodin automaattisesti .zip-paketiksi ja seuraa koodimuutoksia source_code_hash-tarkistussummalla. Eteen luodaan HTTP API Gateway CORS-asetuksineen.

Tietokanta ja IAM-oikeudet: Terraform luo Pay-Per-Request-pohjaisen DynamoDB-taulun, sitoo API Gatewayn kutsumaan Lambdaa (aws_lambda_permission) ja rajaa Lambdan IAM-roolin oikeudet vain kyseiseen tauluun.

Dynaaminen API-osoitteen injektointi (täysi automaatio): Koska jokainen uusi pystytys generoi uuden API Gateway -osoitteen, paikallisessa index.html-tiedostossa käytetään __API_URL__-paikkamerkkiä. Terraformin replace()-funktio hakee uuden API-osoitteen automaattisesti S3-latauksen yhteydessä (app.html) ja laskee päivitetyn md5-tiivisteen (etag). Näin koko destroy → apply -kierto toimii kerralla ilman käsin tehtävää osoitteen vaihtoa.

<img width="1833" height="1522" alt="image" src="https://github.com/user-attachments/assets/98f01e6d-2fec-4faa-99d2-f0ca904a1e9f" />

_________________________________________________________________________________________________________________________

<img width="1056" height="814" alt="image" src="https://github.com/user-attachments/assets/88a8941e-d9ad-4ad4-b99a-8dc26683e057" />

<img width="824" height="258" alt="Näyttökuva 2026-11-17 kello 17 47 07" src="https://github.com/user-attachments/assets/aaf029cc-6fb2-4035-9fc8-1d0189baaf5e" />

_________________________________________________________________________________________________________________________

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

_________________________________________________________________________________________________________________________

🎯 Keskeiset oppimistavoitteet

✅ Moderni 3-kerrosarkkitehtuuri: Frontendin, backendin ja tietokannan selkeä eriyttäminen pilvessä.

✅ Serverless-mallin hyödyt: Automaattinen skaalautuvuus, korkea saatavuus ja kulujen minimoiminen ilman hallittavia virtuaalikoneita.

✅ Pilvitietoturva käytännössä: OAC, pakotettu HTTPS, CORS-rajaukset sekä IAM-roolien Least Privilege -periaate ilman koodiin tallennettuja API-avaimia.

✅ Edistynyt Terraform-automaatio: Koodin automaattinen paketointi (.zip), resurssien välisten riippuvuuksien hallinta sekä dynaaminen sisällön injektointi (replace()).

_________________________________________________________________________________________________________________________

🚀 Jatkokehitys kohti tuotantoympäristöä
Jos CloudDash vietäisiin oikeaan tuotantokäyttöön, seuraavat askeleet olisivat:

Oma verkkotunnus ja sertifikaatti: Amazon Route 53 + AWS Certificate Manager (ACM).

Tiukennettu CORS: allow_origins-säännön rajaaminen tähdestä (*) tarkasti vain oman CloudFront-jakelun tai verkkotunnuksen osoitteeseen.

Suojaus ja rajaukset: AWS WAF -verkkosovelluspalomuuri ja API Gatewayn pyyntörajoitukset (throttling).

Tiimityö ja CI/CD: Terraformin tilatiedoston (tfstate) siirtäminen etä-S3-ämpäriin sekä julkaisujen automatisointi GitHub Actions -putkella.

_________________________________________________________________________________________________________________________

⚠️ Hyvät käytännöt projektissa
No Console Clicks: Kaikki muutokset tehdään vain Terraform-koodiin, jotta infrastruktuuri pysyy versionhallittuna ja toistettavana.

Tietoturva Gitissä: AWS-tunnuksia, terraform.tfstate- tai terraform.tfvars-tiedostoja ei koskaan viedä GitHubiin (.gitignore suojaa nämä).

Kulujen hallinta: Testi- ja demoympäristö puretaan lopuksi komennolla terraform destroy.
  
