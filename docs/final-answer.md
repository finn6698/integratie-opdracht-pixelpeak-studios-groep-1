# Slotvraag
 
> Waarom hebben de uitnodigingspagina, Jellyfin, de wereldkaart en Minecraft verschillende beveiligingslagen nodig, en hoe voorkomen we dat registratie, VPN, proxy of login te veel vertrouwen geeft?
 
## Kort antwoord
 
De vier diensten verschillen in **wie** erbij mag, **wat** er op het spel staat en **welk protocol** ze spreken. Daarom kan één controle niet volstaan:
- De uitnodigingspagina is bewust open en mag dus niets geheims tonen.
- Jellyfin heeft eigen gebruikers en sessies.
- De wereldkaart heeft zelf geen login en steunt volledig op de proxy.
- Minecraft spreekt geen HTTP en kan dus niet achter Traefik of Authentik.
 
Ons uitgangspunt (README, ADR-0002) is dat **netwerktoegang, authenticatie en autorisatie drie aparte controles** zijn. Wie kan verbinden, mag nog niet aanmelden. Wie kan aanmelden, mag nog niet elke dienst gebruiken. Elke laag hebben we apart getest terwijl de andere openstond, want een fout in één laag blijft onzichtbaar zolang een andere laag haar afdekt. Dat toont INC-01.
 
## Per dienst
 
| Dienst | Wie mag erbij | Risico | Lagen (van buiten naar binnen) | Bewijs |
| --- | --- | --- | --- | --- |
| **Uitnodigingspagina** (`join.`) | iedereen in het lab of de tailnet, zonder login | Wordt als onschuldig gezien en vergeten. Wie de backend rechtstreeks bereikt, omzeilt de proxy. Een uitnodigingslink op de pagina zou registratie openzetten. | Tailscale-ACL (tailnet: alleen `tag:edge:53,80`) → Traefik met `secure-headers` → backend gebonden aan `10.20.27.102` + nftables `prerouting` (alleen edge01) → nginx read-only, 64 MB → pagina bevat **geen** uitnodiging: die wordt persoonlijk bezorgd | WEB-01, WEB-02, PRX-03, FAIL-01 (blijft `200` bij uitval van Authentik) |
| **Jellyfin** | `pp-media-users` | Eigen gebruikersdatabase en eigen sessietokens. Poort 8096 zou de proxy en de login omzeilen. Een sessie overleeft een deactivatie in Authentik. | Tailscale-ACL → Traefik (8096 niet rechtstreeks) → Authentik-OIDC met groepsbinding, strikte redirect-URI en PKCE → rolcontrole `pp-media-users` in de plugin → media read-only → offboarding trekt de Jellyfin-devices in | PRX-02, VPN-01, JEL-01, JEL-02, VPN-04 rij 2, JEL-04, JEL-05, IAM-06 |
| **Wereldkaart** (`map.`) | `pp-map-viewers` (+ `pp-it-admins`) | De app (statische nginx) heeft **geen eigen login**. Ze toont alles aan wie de backend bereikt en zou een vervalste identiteitsheader geloven. | Tailscale-ACL → Traefik `strip-identity` → forward auth (proxy provider `pp-map`, groepsbinding) → fail closed bij uitval → backend 8081 gebonden aan `10.20.27.103` + nftables (alleen edge01) | MAP-01, MAP-02, MAP-03, SEC-01 rij 7, IAM-05 rij 5, FAIL-01 |
| **Minecraft** | `group:mc-players` **én** de whitelist | Spreekt geen HTTP, dus Traefik en Authentik zijn niet bruikbaar. Heeft een eigen identiteit (Microsoft-account) en een eigen beheerinterface (RCON, operators). | Tailscale-ACL: alleen `group:mc-players` → `tag:game:25565` (netwerkidentiteit) → nftables op game01 → `online-mode` (echte accounts) → whitelist + `enforce-whitelist` → **geen operators** (`MC_OPS` leeg) → RCON uit → CPU- en RAM-limieten | VPN-02, VPN-03, MC-01, MC-02, IAM-06, INC-01 |
| **Adminapp** (`admin.`) | `pp-it-admins` + TOTP | Hoogste privilege. De app leest de identiteit uit headers; rechtstreeks bereikt gelooft ze `X-authentik-username: akadmin`. | backend alleen voor edge01 → Traefik `strip-identity` → forward auth (proxy provider `pp-admin`) → groepsbinding `pp-it-admins` → TOTP bij elke autorisatie (token validity `hours=1`) → fail closed | IAM-01, IAM-02, SEC-02, IAM-05 rij 5, SEC-01 rij 6, FAIL-01 |
 
**Waarom verschillend?** De join-pagina heeft geen identiteitslaag nodig, omdat ze zelf niets toegang geeft. Jellyfin heeft een eigen login, dus koppelen we die via OIDC aan Authentik in plaats van ervoor te zetten. De kaart en de adminapp hebben geen login, dus doet de proxy (forward auth) dat werk. Minecraft kan niet achter de proxy, dus vervangen een identiteit op netwerkniveau (Tailscale-groep) en een applicatielijst (whitelist) samen de login.
 
## Te veel vertrouwen voorkomen
 
| Vals vertrouwen | Waarom het vals is | Onze tegenmaatregel | Bewijs |
| --- | --- | --- | --- |
| **Registratie:** "wie een account heeft, hoort erbij" | Een account zegt alleen dat iemand een formulier invulde. | Registratie alleen met een persoonlijke uitnodiging die één keer bruikbaar is en kort geldig blijft (*Continue without invitation* uit). Het account komt in `pp-pending-players` **zonder rechten** en als type External (geen portaal). Goedkeuring is een bewuste groepswijziging door een IT-admin en staat in de auditlog. | IAM-03, IAM-04 (hergebruik, verlopen, geen of gewijzigd token geweigerd), IAM-05, IAM-06; bevinding IAM-03 (Internal → External) |
| **VPN:** "wie in de tailnet zit, is vertrouwd" | De tailnet bevat spelers, mediagebruikers en beheerders. Toegang tot het netwerk zegt niets over de rol. | Geen allow-all, deny by omission. Elk lid bereikt alleen DNS en Traefik op edge01. Minecraft alleen voor `group:mc-players`, SSH alleen voor `group:it-admins` met sleutel. Geen subnetrouter (ADR-0004). Policy-tests dwingen bewuste wijzigingen af. Achter de VPN volgt **altijd** nog Authentik of de whitelist. | VPN-01..04, MC-02 rij 1, MGT-01; IAM-06 bevinding A (IT-admin is niet automatisch speler) |
| **Proxy:** "achter de proxy is veilig" en "een header van de proxy is waar" | Een backend die rechtstreeks bereikbaar is, omzeilt de proxy. Een client kan zelf `X-authentik-*`-headers meesturen. Valt de IdP uit, dan mag de proxy niet openvallen. | Backends gebonden aan het labadres + nftables `prerouting` (alleen edge01). Traefik wist de identiteitsheaders van de client vóór forward auth (`strip-identity`). Het outpostpad heeft een eigen router. Bij uitval: fail closed. | PRX-02, PRX-03, IAM-02 (voormeting: rechtstreeks gelooft de app de header; via Traefik `302`), MAP-03, FAIL-01 |
| **Login:** "ingelogd betekent toegang tot alles" | Authenticatie zegt wie je bent, niet wat je mag. Een sessie leeft langer dan het account. | Per applicatie een groepsbinding (een IT-admin zonder `pp-media-users` komt niet in Jellyfin). TOTP voor de adminapp. Offboarding trekt ook Jellyfin-devices, de Tailscale-groep, de whitelist, de operatorrechten en `.env` in. Een gedeactiveerd account krijgt "Invalid password" (geen enumeratie). | JEL-02, MAP-02, SEC-02, IAM-01, JEL-04, IAM-06, INC-01 |
 
## Wat we onderweg leerden
 
- **Elke laag apart testen.** In INC-01 omzeilde een operator de whitelist. Dat bleef bijna drie weken onopgemerkt, omdat de Tailscale-ACL de poort al afschermde. Pas toen we de ACL bewust openzetten voor een speler, werd de fout in de applicatielaag zichtbaar.
- **Een standaard is ook een keuze.** Enrollment maakte standaard Internal-gebruikers (bevinding IAM-03), en het Minecraft-image zette RCON standaard aan. Beide moesten we expliciet uitzetten en testen.
- **Eerst bewijzen dat het gevaar echt is.** De voormeting van IAM-02 toonde dat de adminapp een vervalste header gelooft. Daardoor weten we dat `strip-identity` en de backendfilter allebei nodig zijn, en geen van beide overbodig is.
 
## Resterende risico's (aanvaard)
 
Uit het risicoregister:
- **R4:** één Authentik zonder HA. We vangen dat op met fail closed en break-glass.
- **R7:** backends vertrouwen alles vanaf edge01.
- **R9:** geen TLS. Buiten het lab loopt het verkeer door WireGuard.
- **R10:** edge01 is een single point of failure.
 
Dit zijn bewuste keuzes binnen de scope en het budget van de opdracht. In productie zouden we TLS, een tweede Authentik-instantie en authenticatie tussen proxy en backend (mTLS of signed headers) toevoegen.

