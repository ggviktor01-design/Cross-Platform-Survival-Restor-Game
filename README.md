# Cross-Platform-Survival-Restor-Game

## Dead Contract • 0.0.3 • Hűséges társ

Magyar nyelvű, késő nyári 3D-s házfelújítós túlélőjáték. Egyedül vagy legfeljebb öten játszható közös készlettel. Ez egy tesztelhető előzetes. A Fenyőrév korábbi forrása a hatarfeny-3d ágon maradt. Az új kampány külön mentést használ.

### Indítás

A [0.0.3 kiadásban](https://github.com/ggviktor01-design/Cross-Platform-Survival-Restor-Game/releases/tag/v0.0.3) az AMD64 a 64 bites Intel és AMD számítógépekhez való, az ARM64 a 64 bites ARM Linuxhoz. Mindkét Linux-csomag önálló AppImage. A letöltés helyén a megfelelő parancsot futtasd.

```bash
chmod +x DeadContract-AMD64.AppImage
./DeadContract-AMD64.AppImage
```

```bash
chmod +x DeadContract-ARM64.AppImage
./DeadContract-ARM64.AppImage
```

Ha a FUSE nem érhető el, az indításhoz tedd az `--appimage-extract-and-run` kapcsolót közvetlenül a fájlnév után, például `./DeadContract-AMD64.AppImage --appimage-extract-and-run`.

A DeadContract.apk az Android arm64-v8a változat. Az előzeteshez ideiglenes aláírókulcs készül. Másik kulccsal aláírt későbbi csomaghoz újratelepítés kellhet, ami a telefonon tárolt helyi mentést is törölheti.

### Az első felújítás

- A ház előtt balra lévő faládánál állj meg egy pillanatra. Az anyag automatikusan bekerül a készletbe. A többi ládából gépészeti elemeket, burkolatot és lőszert kapsz.
- Sétálj be a házba az ajtón. Az első műhely a bal hátsó sarokban van. Az első feladathoz 3 fa elég. Amikor a jobb alsó gomb zöld, az építés azonnal végbemegy egyetlen gombnyomással.
- A főháznál 94 kupac hulladékot és négy ládát találsz. Menj közel egy kupachoz, és várd meg a három automatikus mozdulatot. A kitakarított hely végleg tiszta marad az adott háznál.
- A nappal 15, az éjszaka 5 perc aktív játékidő. A visszaszámlálót fent találod. Zombik csak sötétedéskor és éjszaka jelennek meg. A zaj újabb hullámokat vonzhat. Napkeltekor minden zombi eltűnik.
- A karakter a látható ellenségre automatikusan lő. Lőszer nélkül közelharcra vált. A bejáratnál 3 fáért barikád építhető, amit mindkét oldalról elbonthatsz. A szobák közepén és a bejáratnál más a művelet. Mindig a jobb alsó feliratot nézd.
- Minden szobában öt munkafázis van. Ha nincs aktív támadás, a ház előtti indulóponton add át az ingatlant. A megmaradt készlet veled marad.
- Minden anyagbeadás után változik a szoba. Fokozatosan eltűnik a törmelék, megújul a padló és a fal, végül bekerülnek a bútorok, textilek és fények. Az első ház 120, a tizedik 1640 beadást igényel. A játékidőt a gyűjtés, a fejlesztések és a csapat mérete is befolyásolja. Nincs kötelezően kivárandó építési idő. A gyors próba szobánként öt építéssel teljesíthető. A menüben a kétszer megerősített módváltás felülírja a helyi kampányt.

| Művelet | Billentyű | Érintés | Kontroller |
|---|---|---|---|
| Mozgás | WASD | bal kar | bal analóg kar vagy iránygombok |
| Építés, autó, műhely, átadás | E | jobb alsó gomb | A / alsó akciógomb |
| Medkit | H | Medkit | X |
| Kutya etetése a közelében | F | Etetés / Gyógyítás | B |
| Készlet | I | Készlet gomb | Y |
| Menü | Esc | II | Start |
| Gazda indítása | menüből | menüből | X a menüben |

### Éjszakai zsákmány és társ

A zombik legyőzésekor a zsákmány automatikusan a csapat közös készletébe kerül. Az esélyek 70% 2–5 rothadt húsra, 20% egy medkitre és 10% 12 lőszerre. A medkit 40 életpontot gyógyít a használóján, legfeljebb 100-ig. Teljes életerőnél megmarad.

A második háztól az udvaron, az indulási pont mellett vár a kutya. Már az első háznál elkezdhetsz húst gyűjteni. Lépj a kutya mellé és etesd meg. Az 50 húst több részletben is átadhatod. Ezután a kutya követi a csapat egyik tagját, együtt utazik veletek és megharapja a közeli zombikat. A társ közös, az etetés és az életerő mentődik.

Ha a kutya 1%-ra sérül, pihen, amíg nem eteted. Innen 270 hús kell a teljes felépüléséhez. Az etetés annyit használ fel a készletből, amennyi éppen szükséges és rendelkezésre áll. A többlet megmarad. A Készlet panel megmutatja, hány adag hiányzik.

### Utazás

A főbejárattól jobbra álló türkiz autót kék négyzet mutatja a radaron. Lépj mellé és nyisd meg a térképet az E vagy az A gombbal, illetve a jobb alsó gomb megérintésével. A lehetőségek között W/S vagy az iránygombok váltanak, E/A kiválaszt, Esc/B visszalép. A térképen a jelölőt vagy a helyszín kártyáját is megérintheted. Az autóval együtt utazik az egész csapat. A külső helyszínről ugyanígy lehet hazajutni.

| Helyszín | Gyűjthető anyagok |
|---|---|
| Roncstelep | Műanyag, hulladékfa, vas, motor, gumi, ragasztó, lőszer |
| Fatelep | Fa, hulladékfa, ragasztó |
| Építőanyag-telep | Gépészet, burkolat, műanyag, vas, ragasztó, lőszer |

Minden új kiutazáskor 12 gyűjtőpont vár. A mentés betöltése nem számít új útnak. A radaron a világos pontok a még megmaradt készleteket jelölik.

### A négy udvari műhely

A térképen számozott műhelyekben a munka azonnal elkészül. A közös készletet a receptek mellett találod.

1. **Gépműhely** – A csákány öt szintje egyenként az alaphozam 40%-ával növeli a kitermelt anyagot, felfelé kerekítve. A maximális hozam háromszoros. Ez a bónusz a lőszerre és a zombik zsákmányára nem vonatkozik. A szalagfűrész ára 1 motor, 4 vas és 2 gumi. A körfűrészhez 1 motor, 5 vas és 2 műanyag kell.
2. **Asztalosműhely** – Bármelyik fűrésszel 3 hulladékfából és 1 ragasztóból 2 pozdorjalapot készíthetsz. A fűrész megmarad. Két lap 6 épületfára váltható.
3. **Fegyverműhely** – Öt szintig növelhető a lőfegyver és a közelharc sebzése és hatótávja. Lőszert is itt készíthetsz.
4. **Szerelőműhely** – A begyűjtött alapanyagokból gépészeti elemek, burkolat és ragasztó készülhetnek.

### Közös játék

A gazda a menüben a Közös játék indítása gombot választja. A többiek azonos verzióval a gazda helyi IP-címét adják meg a Csatlakozás fölött. A játék közvetlen ENet-kapcsolatot használ a 24567-es UDP porton. A gazda is beleszámít az öt főbe. A hálózati menü nem állítja meg a többieket. Megbízható helyi hálózatra készült, nincs nyilvános szerverlista, bejelentkezés vagy relészolgáltatás.

A Linux-fájl külön szerverként is indítható. Ekkor öt kliens fér el.

```bash
./DeadContract-AMD64.AppImage --headless -- --server
./DeadContract-ARM64.AppImage -- --join 192.168.1.25
```

A mentés a gazdánál a Godot felhasználói mappájában, a save_campaign.json fájlban van. Linuxon alapértelmezés szerint a ~/.local/share/godot/app_userdata/Dead Contract/ mappában találod. Betöltéskor a csapat a mentett helyszínen, az autó mellett indul. A korábbi mentésből a felújítás, a készlet és a még üres kezdőládák átkerülnek. Az új munkamennyiséghez a játék szobánként arányosan, felfelé kerekítve igazítja az eddigi eredményt. A korábbi változattal való közös játékhoz minden résztvevő frissítsen. A kliensek saját kampányát a közös játék nem írja felül.

### Fejlesztés

A projekt Godot 4.5.1 Compatibility módra készült. A scripts/main.gd kezeli a világállapotot, a szerver számításait és a mentést. A scripts/art.gd építi a térbeli modelleket és az ütközőket, a scripts/interface.gd a kezelőfelületet. A tíz helyszín adatai a data/houses mappában vannak. A helyszínek moduláris, egyszintes elrendezések. A grafika stilizált, eljárásból előállított geometriával és textúrával, dinamikus napárnyékkal. A végleges, kézzel készített alaprajzok, a sütött fénytérképek és a hosszú kampány egyensúlytesztje még hiányoznak.

```bash
godot --headless --import
godot --headless -- --check
bash scripts/build_all.sh
```

A Linux-csomagoláshoz a `squashfs-tools`, a `file` és a `curl` szükséges. A `scripts/appimage.sh` az AppImage type2-runtime ellenőrzött változatát használja. A GitHub Actions a 0.0.2-es AppImage fájlokból veszi át a rögzített futtatókörnyezeteket, és ellenőrzi a SHA-256 értéküket. Helyben a `DC_RUNTIME_DIR` változóval adható meg a két runtime fájl mappája, egyébként a szkript az AppImage tárolóból tölt le és csak az egyező változatot fogadja el.

A buildhez szükséges exportmintákat, Android SDK és JDK beállításokat a .github/workflows/contract.yml mutatja. Helyben a Godot Android exporthoz aláírókulcsot is be kell állítani. A saját tartós aláíráshoz használható a DC_KEY és DC_PASSWORD GitHub-titok. A kulcs aliasa contract. Titkos kulcsot ne tegyél a forrásfájlok közé.

A teszt a mozgást, a szimulált kétujjas irányítást és kontrollergombot, a mentés visszatöltését, a falat, ajtót, építést, az anyaglevonást, az utazást, az újratöltést, a nappal és éjszaka határát, a csákányt, a medkitet, a kutya etetését, harcát és gyógyulását, a barkácsolást és a tíz gyorsított átadást ellenőrzi. Az APK-nál az architektúra és az aláírás ellenőrzése történik. A fizikai készülékeken való játékteszt külön feladat.

Godot Engine – Copyright (c) Godot Engine contributors, MIT. [Licenc és harmadik felek](https://godotengine.org/license/).
