# Cross-Platform-Survival-Restor-Game

## Dead Contract • 0.0.1

Magyar nyelvű, késő nyári 3D-s házfelújítós túlélőjáték. Egyedül vagy legfeljebb öten játszható közös készlettel. Ez egy tesztelhető előzetes. A Fenyőrév korábbi forrása a hatarfeny-3d ágon maradt. Az új kampány külön mentést használ.

### Indítás

A [0.0.2 kiadásban](https://github.com/ggviktor01-design/Cross-Platform-Survival-Restor-Game/releases/tag/0.0.2) az AMD64 a 64 bites Intel és AMD számítógépekhez való, az ARM64 a 64 bites ARM Linuxhoz. Mindkét Linux-csomag önálló AppImage. A letöltés helyén a megfelelő parancsot futtasd.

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
- A négy lerakatot szám jelöli a radaron. Az 1-es a fa, a 2-es a gépészet, a 3-as a burkolat, a 4-es a lőszer. A zöld négyzet a ház. A piros lerakatkapuk nyitva vannak. A kitermelés és az építés zajt kelt. A zsákmánnyal a házig követhetnek a zombik, ha távozás előtt nem zárod le a kaput.
- A karakter a látható ellenségre automatikusan lő. Lőszer nélkül közelharcra vált. A bejáratnál 3 fáért barikád építhető, amit mindkét oldalról elbonthatsz. A szobák közepén és a bejáratnál más a művelet. Mindig a jobb alsó feliratot nézd.
- Minden szobában öt munkafázis van. A végső támadás után a ház előtti indulóponton add át az ingatlant. A megmaradt készlet veled marad.
- A normál kampány házanként nagyjából 1660 részfeladatot oszt el a szobák között. A 30 óra házanként becslés, amit az utazások, az anyagfelhasználás és a játékosok száma módosít. Nincs kötelezően kivárandó építési idő. A gyors próba szobánként öt építéssel teljesíthető. A menüben a kétszer megerősített módváltás felülírja a helyi kampányt.

| Művelet | Billentyű | Érintés | Kontroller |
|---|---|---|---|
| Mozgás | WASD | bal kar | bal analóg kar vagy iránygombok |
| Építés, kapu, átadás | E | jobb alsó gomb | A / alsó akciógomb |
| Menü | Esc | II | Start |
| Gazda indítása | menüből | menüből | X a menüben |

### Közös játék

A gazda a menüben a Közös játék indítása gombot választja. A többiek azonos verzióval a gazda helyi IP-címét adják meg a Csatlakozás fölött. A játék közvetlen ENet-kapcsolatot használ a 24567-es UDP porton. A gazda is beleszámít az öt főbe. A hálózati menü nem állítja meg a többieket. Megbízható helyi hálózatra készült, nincs nyilvános szerverlista, bejelentkezés vagy relészolgáltatás.

A Linux-fájl külön szerverként is indítható. Ekkor öt kliens fér el.

```bash
./DeadContract-AMD64.AppImage --headless -- --server
./DeadContract-ARM64.AppImage -- --join 192.168.1.25
```

A mentés a gazdánál a Godot felhasználói mappájában, a save_campaign.json fájlban van. Linuxon alapértelmezés szerint a ~/.local/share/godot/app_userdata/Dead Contract/ mappában találod. Betöltéskor a csapat a ház elé kerül. A kliensek saját kampányát a közös játék nem írja felül.

### Fejlesztés

A projekt Godot 4.5.1 Compatibility módra készült. A scripts/main.gd kezeli a világállapotot, a szerver számításait és a mentést. A scripts/art.gd építi a térbeli modelleket és az ütközőket, a scripts/interface.gd a kezelőfelületet. A tíz helyszín adatai a data/houses mappában vannak. A helyszínek moduláris, egyszintes elrendezések. A grafika stilizált, eljárásból előállított geometriával és textúrával, dinamikus napárnyékkal. A végleges, kézzel készített alaprajzok, a sütött fénytérképek és a hosszú kampány egyensúlytesztje még hiányoznak.

```bash
godot --headless --import
godot --headless -- --check
bash scripts/build_all.sh
```

A Linux-csomagoláshoz a `squashfs-tools`, a `file` és a `curl` szükséges. A `scripts/appimage.sh` az AppImage type2-runtime ellenőrzött változatát használja. A GitHub Actions a 0.0.2-es AppImage fájlokból veszi át a rögzített futtatókörnyezeteket, és ellenőrzi a SHA-256 értéküket. Helyben a `DC_RUNTIME_DIR` változóval adható meg a két runtime fájl mappája, egyébként a szkript az AppImage tárolóból tölt le és csak az egyező változatot fogadja el.

A buildhez szükséges exportmintákat, Android SDK és JDK beállításokat a .github/workflows/contract.yml mutatja. Helyben a Godot Android exporthoz aláírókulcsot is be kell állítani. A saját tartós aláíráshoz használható a DC_KEY és DC_PASSWORD GitHub-titok. A kulcs aliasa contract. Titkos kulcsot ne tegyél a forrásfájlok közé.

A teszt a mozgást, a szimulált kétujjas irányítást és kontrollergombot, a mentés visszatöltését, a falat, ajtót, építést, az anyaglevonást, a lerakat elhagyását és a tíz gyorsított átadást ellenőrzi. Az APK-nál az architektúra és az aláírás ellenőrzése történik. A fizikai készülékeken való játékteszt külön feladat.

Godot Engine – Copyright (c) Godot Engine contributors, MIT. [Licenc és harmadik felek](https://godotengine.org/license/).
