# Cross-Platform-Survival-Restor-Game

## Dead Contract • 0.0.5 • Útszéli kincsek

Magyar nyelvű, késő nyári 3D-s házfelújítós túlélőjáték. Egyedül vagy legfeljebb öten játszható személyes készletekkel. Ez egy tesztelhető előzetes. A Fenyőrév korábbi forrása a hatarfeny-3d ágon maradt. Az új kampány külön mentést használ.

### Indítás

A [0.0.5 kiadásban](https://github.com/ggviktor01-design/Cross-Platform-Survival-Restor-Game/releases/tag/v0.0.5) az AMD64 a 64 bites Intel és AMD számítógépekhez való, az ARM64 a 64 bites ARM Linuxhoz. Mindkét Linux-csomag önálló AppImage. A letöltés helyén a megfelelő parancsot futtasd.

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
- A főháznál kétszáznál több tárgyat találsz. Menj közel a kupacokhoz, fákhoz, hordókhoz, kerítésekhez vagy roncsokhoz. A karakter magától bontani kezd. A zsákmányt alul látod, a tárgyak fölött nincs név vagy állapotjelző. A kitakarított hely végleg tiszta marad az adott háznál.
- A nappal 15, az éjszaka 5 perc aktív játékidő. Az óra 04:00-tól 22:00-ig mutat nappalt. Egy játékbeli óra 50 másodperc, a nap sorszáma éjfélkor nő. Zombik csak sötétedéskor és éjszaka jelennek meg. A zaj újabb hullámokat vonzhat. Napkeltekor minden zombi eltűnik.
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
| Hátizsák bővítése | U | +250 hely | A |

### Éjszakai zsákmány és társ

A zombik legyőzésekor a zsákmány automatikusan a győztes játékos készletébe kerül. Az esélyek 70% 2–5 rothadt húsra, 20% egy medkitre és 10% 12 lőszerre. A medkit 40 életpontot gyógyít a használóján, legfeljebb 100-ig. Teljes életerőnél megmarad.

A második háztól az udvaron, az indulási pont mellett vár a kutya. Már az első háznál elkezdhetsz húst gyűjteni. Lépj a kutya mellé és etesd meg. Az 50 húst több részletben is átadhatod. Ezután a kutya követi a csapat egyik tagját, együtt utazik veletek és megharapja a közeli zombikat. A társ közös, az etetés és az életerő mentődik.

Ha a kutya 1%-ra sérül, pihen, amíg nem eteted. Innen 270 hús kell a teljes felépüléséhez. Az etetés annyit használ fel a készletből, amennyi éppen szükséges és rendelkezésre áll. A többlet megmarad. A Készlet panel megmutatja, hány adag hiányzik.

### Utazás

A főbejárattól jobbra álló türkiz autót kék négyzet mutatja a radaron. Lépj mellé és nyisd meg a térképet az E vagy az A gombbal, illetve a jobb alsó gomb megérintésével. A lehetőségek között W/S vagy az iránygombok váltanak, E/A kiválaszt, Esc/B visszalép. A térképen a jelölőt vagy a helyszín kártyáját is megérintheted. Az autóval együtt utazik az egész csapat. A külső helyszínről ugyanígy lehet hazajutni.

| Helyszín | Gyűjthető anyagok |
|---|---|
| Roncstelep | Műanyag, hulladékfa, vashulladék, motor, gumi, ragasztó, lőszer |
| Fatelep | Fa, hulladékfa, ragasztó |
| Építőanyag-telep | Gépészet, burkolat, műanyag, vashulladék, ragasztó, lőszer |
| Barkácsáruház | Festék, ragasztó, motor, gumi, gépészet, műanyag, fa, vashulladék, burkolat, medkit, lőszer és hulladékfa |
| Benzinkút | Kútoszlopok, abroncsok, roncsok, hűtő, bolti polcok és alkatrészek |
| Napraforgó étterem | Asztalok, ülőfülkék, hűtők és konyhapultok, fa, műanyag, gépészet és vashulladék |

A külső helyszínek új kiutazáskor feltöltődnek. A mentés betöltése nem számít új útnak. A radaron a világos pontok a közelben maradt tárgyakat jelölik. A rozsdás csövek és autóroncsok vashulladékot adnak. A roncsokból motort vagy gumit is kaphatsz. A saját autó, a műhelyek, a főépületek tartószerkezete és egyes díszletek megmaradnak.

### A csapat autója

Az otthoni autónál válaszd a térkép alján az **Autófejlesztés** gombot vagy nyomd meg a 7-est. A saját anyagaidból a teljes csapat járművét fejleszted. Áganként három szint van. A költségeket a menüben látod.

| Fejlesztés | Hatás |
|---|---|
| Tetőkosár | Szintenként egy extra darab a külső helyszíneken gyűjtött elsődleges anyagból, a lőszer és a medkit kivételével. |
| Csörlő | A hat ütést igénylő nagy tárgyakhoz szintenként eggyel kevesebb ütés kell. |
| Fényszórósor | Nagyobb és világosabb fénykör az autó körül sötétedés után. |

### A négy udvari műhely

A térképen számozott műhelyekben a munka azonnal elkészül. A saját készletedet a receptek mellett találod.

1. **Gépműhely** – A csákány öt szintje egyenként az alaphozam 40%-ával növeli a kitermelt anyagot, felfelé kerekítve. A maximális hozam háromszoros. Ez a bónusz a lőszerre és a zombik zsákmányára nem vonatkozik. A szalagfűrész ára 1 motor, 4 vashulladék és 2 gumi. A körfűrészhez 1 motor, 5 vashulladék és 2 műanyag kell.
2. **Asztalosműhely** – Bármelyik fűrésszel 3 hulladékfából és 1 ragasztóból 2 pozdorjalapot készíthetsz. A fűrész megmarad. Két lap 6 épületfára váltható.
3. **Fegyverműhely** – Öt szintig növelhető a lőfegyver és a közelharc sebzése és hatótávja. Lőszert is itt készíthetsz.
4. **Szerelőműhely** – A begyűjtött alapanyagokból gépészeti elemek, burkolat és ragasztó készülhetnek.

### Hátizsák és felújítás

Az **I** billentyű, a **Készlet** érintőgomb vagy a kontroller **Y** gombja nyitja a hátizsákot. Ugyanott látható a 14 tárgyfajta, a saját életerőd, a csákányod, a lőfegyvered és a közelharci fejlesztésed. Fajtánként 1000 darabot vihetsz. Minden bővítés 8 műanyagba és 4 gumiba kerül. Érintsd meg a +250 gombot, vagy nyomd meg az U vagy az A gombot. Négy bővítéssel típusonként 2000 darab fér el. Ha már csak egy darab fér be, egy nagyobb kupacból is csak egy kerül hozzád. A megtelt típusból a karakter nem kezd új kupacot bontani.

A beltér a munka 90%-a. A ház mind a négy oldalán kívülről, a fal közelében végezd el a javítást, majd a festést. A festéket a barkácsáruház felborult polcai mögött találod. A roncstelep sárga körébe belépve 0,02% (1 az 5000-hez) eséllyel ereszkedik le segélycsomag. A csapat csak akkor próbálkozhat újra, ha mindenki kilépett a jelölés környékéről. A földet ért csomaghoz legyen hely 4 medkitnek, 60 lőszernek és 12 vashulladéknak.

Androidon alapból a Takarékos grafika indul. A főmenüben és szünet közben válthatsz. A takarékos mód csökkenti a növényzet sűrűségét és a részecskék számát, elhagyja a dinamikus napárnyékot, az MSAA-t és a statikus elemek háromirányú textúrázását. A pálya ütközései és a begyűjthető mennyiségek azonosak.

### Közös játék otthoni hálózaton

1. Mindenki indítsa el a 0.0.5-öt ugyanazon a helyi hálózaton. A Profil menüben válassz 3–18 karakteres nevet. Az azonosító helyben készül, a név módosításával megmarad. Egy felhasználói adatmappához egy játékosprofil tartozik.
2. Mindketten nyissátok meg a **Barátok és közös játék** menüt. Jelöld a társadat a nevére koppintva. Ő a te nevednél fogadja el a kérelmet. A név alatti azonosító segít megkülönböztetni a névrokonokat.
3. A gazda válassza a **Baráti játék indítása** gombot. A vendég a **Csatlakozás** felirat megjelenésekor koppintson a gazda nevére. Kontrolleren az iránygombok és az A, billentyűzeten a nyilak és az Enter használhatók.
4. A gazdával együtt öten lehettek. Az utazás, a gépek, a kutya és a ház közös. A személyes felszerelés minden világban külön fejlődik. A gazda menti a vendégek készletét a helyi profilazonosítójukhoz. A saját kampányod a kilépéskor visszatöltődik.

Az eszközöknek el kell érniük egymást a helyi hálózaton. A játék a 24567-es UDP portot használja, a névkeresés a 24568-as porton indul. A vendég-Wi-Fi eszközizolációja vagy a helyi tűzfal megakadályozhatja a keresést. A gépek órája legfeljebb két perccel térjen el. A rendszer megbízható otthoni hálózatra készült, a játékforgalom nincs titkosítva. Nincs internetes fiók vagy felhőmentés.

### Saját Linux-szerver

Mindkét AppImage tartalmazza a képernyő nélkül indítható szervert. Öt játékost fogad, üresen a játékidő megáll. ARM64 gépen a fájlnévben cseréld az AMD64 részt ARM64-re.

```bash
./DeadContract-AMD64.AppImage --headless -- --server --name Otthon
```

A játékos jelölje be az **Otthon** nevet. A szerver termináljában megjelenik a név és egy 12 jegyű azonosító. A saját szervergépeden egy második terminálban, ugyanazzal a Linux-felhasználóval futtasd a következő parancsot. A példában szereplő azonosító helyére a kérelemben látott értéket írd.

```bash
./DeadContract-AMD64.AppImage --headless -- --approve 012345abcdef
```

A jóváhagyás után a játékos az Otthon névre kattintva beléphet. A szerver külön profilt és külön világot használ.

### Mentés

A Linux-adatmappa alapértelmezés szerint `~/.local/share/godot/app_userdata/Dead Contract/`. A saját kampány a `save_campaign_005.json`, a külön szerveré a `dedicated_005.json`. Első induláskor a játék a 0.0.4 megfelelő mentését olvassa be. Az egyéni kampány a korábbi `save_campaign.json` fájlból is betölthető. Az eredeti fájlok érintetlenek maradnak. A régi közös készlet a gazdához kerül. A teljes adatmappáról készíts privát biztonsági másolatot. A profilhoz tartozó .key fájlokat tartsd titokban, ezek nélkül új azonosító készül.

### Fejlesztés

A projekt Godot 4.5.1 Compatibility módra készült. A scripts/salvage.gd osztja el a tárgyakat, a scripts/objects.gd építi a bontható modelleket. A scripts/main.gd kezeli a világállapotot, a szerver számításait és a mentést. A scripts/art.gd építi a térbeli modelleket és az ütközőket, a scripts/interface.gd a kezelőfelületet. A tíz helyszín adatai a data/houses mappában vannak. A helyszínek moduláris, egyszintes elrendezések. A grafika stilizált, eljárásból előállított geometriával és textúrával, dinamikus napárnyékkal. A végleges, kézzel készített alaprajzok, a sütött fénytérképek és a hosszú kampány egyensúlytesztje még hiányoznak.

```bash
godot --headless --import
godot --headless -- --check
bash tests/lan.sh
mkdir -p /tmp/photos
godot --audio-driver Dummy -- --photos
bash scripts/build_all.sh
```

A --photos kapcsoló az első házból menti ki a főmenü hátterét a title.jpg fájlba. A kiadás ezt automatikusan elvégzi. A hálózati próba két külön adatmappában indítja a gazdát és a vendéget, majd újraindítja a vendéget.

A Linux-csomagoláshoz a `squashfs-tools`, a `file` és a `curl` szükséges. A `scripts/appimage.sh` az AppImage type2-runtime ellenőrzött változatát használja. A GitHub Actions a 0.0.2-es AppImage fájlokból veszi át a rögzített futtatókörnyezeteket, és ellenőrzi a SHA-256 értéküket. Helyben a `DC_RUNTIME_DIR` változóval adható meg a két runtime fájl mappája, egyébként a szkript az AppImage tárolóból tölt le és csak az egyező változatot fogadja el.

A buildhez szükséges exportmintákat, Android SDK és JDK beállításokat a .github/workflows/contract.yml mutatja. Helyben a Godot Android exporthoz aláírókulcsot is be kell állítani. A saját tartós aláíráshoz használható a DC_KEY és DC_PASSWORD GitHub-titok. A kulcs aliasa contract. Titkos kulcsot ne tegyél a forrásfájlok közé.

A teszt a mozgást, a szimulált kétujjas irányítást és kontrollergombot, a mentés visszatöltését, a falat, ajtót, építést, az anyaglevonást, az utazást, az újratöltést, az éjfélt, a nappal és éjszaka határát, a jármű fejlesztéseit és a bontást, a csákányt, a medkitet, a kutya etetését, harcát és gyógyulását, a barkácsolást és a tíz gyorsított átadást ellenőrzi. Az APK-nál az architektúra és az aláírás ellenőrzése történik. A fizikai készülékeken való játékteszt külön feladat.

Godot Engine – Copyright (c) Godot Engine contributors, MIT. [Licenc és harmadik felek](https://godotengine.org/license/).
