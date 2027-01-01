# Határfény – 0.1.0

Önálló, egypályás, magyar nyelvű téli felfedezőjáték. A grafika és a játéklogika saját készítésű. Nem a Frost World lefordított változata, nem használja az APK-t vagy annak mentéseit.

## Futtatás

Az architektúrát az uname -m mutatja meg. x86_64 esetén az amd64, aarch64 esetén az arm64 csomagot válaszd. Csomagold ki írható helyre, majd a kicsomagolt mappában futtasd:

    ./Hatarfeny

A futtatáshoz 64 bites Linux, glibc, az SDL2 (libSDL2-2.0.so.0) és a Cairo (libcairo.so.2) futtatókönyvtár, illetve egy ékezetes karaktereket támogató betűtípus szükséges. A megjelenítés SDL-en át működik Wayland vagy X11 alatt. A grafika CPU-n készül. A játék hang nélküli.

## Cél

Gyűjts legalább 3 fát, és fejleszd a tűzhelyet. Három alkatrésszel meg tudod erősíteni a lapátot a műhelynél. Törj fel két jégtömböt az akkumulátorokért, majd indítsd újra a rádióadót északkeleten. Az arany nyíl a következő cél irányát jelöli. A tábori tűz mellett újra felmelegszel. Kihűléskor visszakerülsz a táborba, a készleted megmarad.

- WASD vagy nyilak – mozgás
- E nyomva tartva a cél mellett – gyűjtés vagy fejlesztés
- F11 – teljes képernyő
- Esc – szünet vagy folytatás
- R, majd Enter a menüben vagy győzelem után – új játék
- Q a menüben – mentés és kilépés

Az automatikus mentés az SDL felhasználói adatmappájába kerül (alapból ~/.local/share/NorthernStation/Hatarfeny/state-v1).

## Fordítás és ellenőrzés

C11 fordítóval és a fenti futtatókönyvtárakkal az adott gép saját architektúrájára:

    sh build.sh
    SDL_VIDEODRIVER=dummy ./Hatarfeny --test

A próba a célokhoz helyezi a szereplőt, ellenőrzi a gyűjtést, a fejlesztéseket, a győzelmet, a kihűlést, a mozgást, majd kirajzol egy képkockát a preview.png fájlba. A próba nem olvassa és nem írja a mentésedet.
