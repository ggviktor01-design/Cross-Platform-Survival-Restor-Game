# Határfény • Fenyőrév 0.2.0

Önálló, magyar nyelvű 3D-s gyűjtögetős játék Linuxra. A cél az északi jeladó beindítása. A 12 fejlesztés után is bejárhatod a vidéket.

## Indítás

A géphez való tar.gz csomagot bontsd ki, majd a Fenyorev mappában indítsd a `./Hatarfeny3D` parancsot. A Ryzen és Intel PC-khez az amd64 csomag való. A 64 bites ARM Linuxhoz az arm64 csomagot használd. A csomag azonos architektúrájú Linux asztali környezetet, SDL2-t, Cairo-t, C++ futtatókönyvtárat és magyar ékezetes betűkészletet igényel. Ubuntu 24.04 alatt szükség esetén a `sudo apt install libsdl2-2.0-0 libcairo2 fonts-dejavu-core` paranccsal telepítheted a függőségeket. A grafika szoftveresen készül, a belső felbontás 1280 × 720.

## Első lépések

- WASD vagy nyilak a mozgáshoz. Érintéssel tedd le az ujjad a játéktérre és húzd a kívánt irányba. Elengedéskor a karakter megáll. Egérrel is húzhatod.
- Sétálj közel egy fenyőhöz, majd maradj mellette. A karakter magától üt, és automatikusan felveszi a nyersanyagot. Két fenyő és egy szikla elég az első műhelyhez. A részleges sérülés megmarad. A lelőhelyek 32–44 másodperc után újra használhatók.
- A sárga nyíl az első hiányzó nyersanyag vagy a következő építés irányát mutatja. Az akadályokat kerüld meg. A bal felső sarokban a költséget, jobbra a teljes készletedet látod.
- A jelölt helyen nyomd meg az E gombot vagy érintsd meg az Építés feliratot. A szerszámok fejlesztése automatikusan életbe lép.
- A harmadik fejlesztés után kelj át keletre a hídon. A piros ládákból fémet nyersz. A hetedik fejlesztés megnyitja a roncsteleptől északra fekvő kristálymezőt. A fűrésztelep és a kőzúzó aktív játék közben termel.
- Az M vagy a Térkép gomb megmutatja a bejárható területeket és a nyersanyagokat. A fehér kör te vagy, a narancssárga gyűrű az építkezés.
- Esc vagy a jobb felső szünet gomb nyitja a menüt. F11 vált a teljes képernyő és ablak között. Az újrakezdés előtt a játék megerősítést kér.

## Mentés és fordítás

A mentés automatikus ötmásodpercenként, építésnél, szünetben és szabályos kilépéskor. Az alapértelmezett hely `~/.local/share/NorthernStation/Hatarfeny3D/fenyorev.save`, az XDG_DATA_HOME beállítása módosíthatja. A korábbi kétdimenziós változat mentését külön tárolja.

A csomag a teljes játékforrást is tartalmazza. A `sh build.sh` újrafordítja g++ használatával. A `SDL_VIDEODRIVER=dummy ./Hatarfeny3D --test` elkülönített tesztmentéssel ellenőrzi a játékot és öt PNG képet ír az aktuális mappába. A teszt közvetlenül a lelőhelyekhez helyezi a szereplőt a gazdaság ellenőrzéséhez, külön teszteli a mozgást, a híd és a kapu átjárhatóságát, valamint szimulált érintéseket küld az eseménykezelőnek.
