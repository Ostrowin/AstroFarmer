# Astro Farmer: ToDo

Ostatnia aktualizacja: 2026-11-11 · Kierunek: **Żywa planeta** ([Design_Zywa_Planeta.md](Design_Zywa_Planeta.md)) · Wygląd: **[docs/Styl_graficzny.md](docs/Styl_graficzny.md)** (finalny od 2026-12-22) · Pula pomysłów: [Pomysly_rozszerzen.md](Pomysly_rozszerzen.md)

**Zasada nadrzędna:** jeden etap naraz. Nie zaczynaj kolejnego etapu, dopóki poprzedni nie przeszedł swojego testu. Każdy etap kończy się grywalnym buildem i jednym playtestem.

Kody w nawiasach (np. `K1`, `N2`) odnoszą się do pomysłów w [Pomysly_rozszerzen.md](Pomysly_rozszerzen.md).

---

## 🎯 Teraz: zadanie na ten tydzień

- [x] Scena **"jedna grządka"**: kapsuła jako postać, kamera za plecami, jedno nasiono, 3 etapy wzrostu, zbiór z efektem i dźwiękiem.
- [x] Atrapa "drzwi wyprawy": przejście przez nie = +1 cykl = +1 etap wzrostu (test docelowej pętli cykli, bez czekania).
- [x] Zbiór oddaje 1-2 nasiona, więc można od razu posadzić znowu.
- [x] Dać zagrać 1 osobie bez podpowiedzi (2026-11-20, kuzyn): gra się podoba, ale **za mało rzeczy do zobaczenia**. Odpowiedź: powiększamy obie mapy (baza i łąka) i zapełniamy je.

---

## M0. Przygotowanie projektu

- [x] Zainstalować najnowszą stabilną wersję Godot 4.x (jest 4.7.2 w `D:\Programy\Godot`).
- [x] `git init` w folderze projektu + `.gitignore` dla Godota (folder `.godot/`), `.gitattributes`, `.editorconfig`.
- [x] Dokumenty (baza wiedzy, podsumowanie, design, pomysły, ToDo) zostają w katalogu głównym, żeby linki między nimi działały. Raporty z playtestów trafiają do `docs/`.
- [x] Struktura folderów: `scenes/` (+ `levels/`, `ui/`), `scripts/` (+ `autoload/`), `data/plants/`, `data/creatures/`, `art/models/`, `art/textures/`, `audio/music/`, `audio/sfx/`, `tests/`, `docs/`.
- [x] Fizyka Jolt ustawiona w `project.godot`.
- [x] Pipeline grafiki (2026-11-12): własne modele w Blenderze (przez Blender MCP) → eksport `.glb` do `art/models/`. Źródła `.blend` w `art/source/` (z `.gdignore`, Godot ich nie importuje). Pierwszy model: gracz (farmer w ogrodniczkach i słomianym kapeluszu, szkielet 20 kości, animacje Idle/Run/Sprint/Dash/Shoot/Jump).
  - [x] Nowy bieg i sprint (2026-11-15, `tools/blender/player_locomotion.py`): stopy przyklejone do ziemi przy 5 i 8,5 m/s (przetaczanie z pięty na palce), podskok i skręt bioder, przeciwskręt barków, machanie rąk, głowa prosto. Eksport bez przesunięcia o 1 klatkę (pętle bez zacięcia). Porównanie: `art/source/sketches/anim_*.gif`.
  - [x] Nowe Idle, Jump i Dash (2026-11-15, ten sam skrypt): Idle 4 s (oddech, przenoszenie ciężaru, rozglądanie się), Jump (ręce w górę przy odbiciu, w szczycie na boki, nogi do lądowania; ostatnia klatka trzymana do ziemi), Dash (wypad z rękami w tył, poza gotowa w 2. klatce, bo dash trwa 0,18 s). Stare wersje w pliku jako `*_old`. Zostaje stary Shoot (tylko góra ciała).
  - Rośliny (2026-11-12): 5 gatunków × 3 etapy w `art/source/plants.blend`, eksport do `art/models/plants/<id>.glb`, dojrzałe 1.1-1.45 m. Animacje w kodzie (`plant.gd`): kołysanie z własnym rytmem, pulsujące świecenie, oddychająca paszcza Snappera, falujący kapelusz Boomshrooma, krążące krople Mgielnika. Mutacje przemalowują materiały modelu. Tekstury i materiały można robić w TextureCraft/MaterialCraft (ArtCraft, CLI w `D:\Programy\Craft`).
- [x] Autoload `GameState`: cykl, odkrycia, zasoby, Równowaga biomów, Uwaga planety, zapis/wczytanie JSON.
- [x] Mapa klawiszy: WASD ruch, Spacja skok, Shift sprint, E interakcja, LPM narzędzie, Q skan, F9 następny cykl (debug).
- [x] Scena startowa `scenes/main.tscn` (dolina, światło, niebo, atrapa postaci, HUD z cyklem).
- [x] Test `tests/test_game_state.gd` (16 sprawdzeń, przechodzi).

## M1. Rdzeń: czy sadzenie jest fajne?

**Test etapu:** tester sam z siebie sadzi kilka roślin i chce zobaczyć, co wyrośnie.

- [x] Postać TPP: `CharacterBody3D` + ruch, skok, sprint (`scenes/player/player.tscn`).
- [x] Kamera za plecami w stylu Risk of Rain 2: `SpringArm3D` + `Camera3D`, bez przenikania przez ściany.
- [x] Mały teren Zielonej doliny: blockout z prostych brył (`scenes/levels/valley.tscn`): chatka, staw, drzwi wyprawy, skały, drzewa, góry w tle.
- [x] Dane roślin jako `Resource` (`scripts/data/plant_data.gd` + `data/plants/*.tres`).
- [x] Swobodne sadzenie: podgląd miejsca (zielony/czerwony) + informacja, **dlaczego** nie można tu posadzić: brak nasion, to nie gleba, za stromo, za daleko, za blisko innej rośliny.
- [x] Wzrost w etapach z wyraźną zmianą modelu i krótką animacją "podskoku".
- [x] Zbiór: efekt cząsteczkowy, dźwięk, przedmiot leci do plecaka. Zbiór oddaje 1-2 nasiona.
- [x] Podlewanie (konewka, 5 porcji, napełnianie w stawie). Spragniona roślina ma kropelkę nad sobą i suchą glebę.
- [x] 3 pierwsze gatunki: Voidberry (jedzenie), Crystal Bloom (surowiec, bez wody, rośnie wolno), Snapper (roślina-narzędzie, daje tylko nasiona).
- [x] Czas farmy w **cyklach** (1 wyprawa = 1 cykl) + F9 przewija cykl, F10 nowa gra (debug).
- [x] Zapis i wczytanie gry (JSON, autozapis po każdej zmianie farmy i przy zamknięciu okna).
- [x] Bonus: dojrzały Snapper śledzi gracza głową i kłapie, gdy ten podejdzie za blisko.
- [x] Testy: `tests/test_farm_loop.tscn` (22 sprawdzenia pętli farmy) + podgląd roślin `tests/showcase.tscn`.
- [x] Prawdziwe dźwięki zamiast syntezy (2026-11-14). Paczki CC0 (Kenney, OpenGameArt; spis w `audio/LICENSES.md`), składane skryptem `tools/audio/build_sounds.py` do `audio/sfx/<zdarzenie>/<a|b|c>/`.
    - Każde zdarzenie ma 2-3 kandydatów po kilka wersji; gra losuje wersję i lekko zmienia wysokość. Wybór w `audio/sfx/picks.json`.
    - Nowe: kroki (trawa, grządka, bieg), klik latarki, klik i najechanie na przyciski, tła dnia i nocy dla bazy i łąki (przenikają się z zegarem).
    - Szyny głośności SFX, Ambient, Music.
    - [x] Kandydaci dźwięków (2026-11-20, decyzja autora): gra losuje kandydata (a, b, c) przy każdym odtworzeniu, zamiast grać jednego wybranego. `picks.json` wybiera już tylko pętle tła.
    - [x] Suwaki głośności (SFX / tło / muzyka) w menu głównym (Settings) i w menu pauzy pod Esc, zapis w `user://settings.cfg` (2026-11-15). Tam też przełącznik pełnego ekranu (F11 / Alt+Enter).
    - [ ] Wiatr jako osobna warstwa tła: **autor dostarczy nagranie** (ambient z YouTube); wtedy pętla 20-40 s bez szwu pod `amb_*`.
    - [x] Muzyka menu: **„Star Rodeo”** (epicka orkiestra + country, ok. 80 s), skomponowana w SoundCraft na próbkach VSCO 2 CE (`tools/audio/star_rodeo.py`, sesja do edycji: `D:/Audio/Sessions/StarRodeo/star_rodeo.scraft`). W grze muzyka cichnie.
    - [x] Muzyka bossa na później: **„Boss Rodeo”** (electro + country, e-moll, 132 BPM, ok. 95 s): przesterowany galopujący bas, stopa na ćwierćnuty, fiddle i lead grają hoedown, w breaku „train beat” i harfa jako banjo, okrzyki robo-kowboja „yee-haw” (synteza formantowa, `tools/audio/fx_synth.py`). Skrypt: `tools/audio/boss_rodeo.py`, sesja: `D:/Audio/Sessions/BossRodeo/boss_rodeo.scraft`. Plik: `audio/music/boss_rodeo.ogg` (jeszcze nigdzie niepodpięty).
    - [x] Druga muzyka bossa: **„Rodeo Rave”** (agresywny hard rave + country, f-moll, 150 BPM, ok. 82 s; własny utwór w klimacie Little Big, nie kopia): przesterowana stopa hardstyle strojona pod akordy, przesterowany bas na offbeatach (w drugim dropie „rolling”), piszczący lead, fiddle i banjo w hoedownie, chór HEY!/HA!/HOO! strojony do f-moll, YEE-HAW przed dropami, nagły koniec. Skrypt: `tools/audio/rodeo_rave.py` (wspólne składanie: `tools/audio/sc_song.py`), sesja: `D:/Audio/Sessions/RodeoRave/rodeo_rave.scraft`. Plik: `audio/music/rodeo_rave.ogg`.
    - [x] Trzecia muzyka bossa: **„Stampede”** (twarda elektronika z akcentami country, c-moll, 152 BPM, ok. 86 s). Brzmienie dostrojone pomiarami do utworu-odniesienia „Hardcore American Cowboy” (Little Big; tylko proporcje: pasma, subbas, głośność, gęstość dołu; bez melodii): stopa z czystym subem na ok. 49 Hz przez cały beat i przesterem tylko w górnej warstwie, bas z czystym subem i brudną warstwą na każdej szesnastce, jasna góra, prawie stała energia, -10 LUFS. Skrypt: `tools/audio/stampede.py`, sesja: `D:/Audio/Sessions/Stampede/stampede.scraft`.
    - [x] **„Hoedown Circuit”** (wyraźny elektroniczny beat + czyste country z dużą ilością banjo, E-dur, 144 BPM, ok. 93 s; inspiracja: tempo i charakter „Country Boy” Alana Jacksona, bez melodii). Krótka stopa z przerwami, klaśnięcie z werblem na 2 i 4, country „boom-chick” (kontrabas pizzicato + sub), w refrenie bas na offbeatach, banjo z modelu fizycznego (Karplus-Strong, `fx_synth.banjo_note`) w rollach Scruggsa, ostatni refren o cały ton wyżej. Wyrazistość pulsu zmierzona: akcenty na beatach +5..7 dB ponad resztę (w „Stampede” ok. +1,6). Skrypt: `tools/audio/hoedown_circuit.py`, sesja: `D:/Audio/Sessions/HoedownCircuit/hoedown_circuit.scraft`.
    - [x] **Muzyka bazy „Homestead”** (spokojna, akustyczna, bez elektroniki i perkusji; G-dur, 66 BPM, pętla 32 takty ok. 116 s bez szwu): łagodne banjo z modelu fizycznego gra palcami, cicha wiolonczela, miękkie smyczki, skrzypce z wolną melodią, harfa. Gra w bazie cicho (-12 dB) pod tłem natury; na wyprawie cichnie. Skrypt: `tools/audio/homestead.py`.
    - [x] **„Heavy Pulse”** (prawie sam rytm, 60 BPM, f-moll, ok. 100 s): krótka stopa + głęboki bas 808 (F1 ok. 44 Hz, z saturacją; nuty skrócone, żeby bas pulsował z rytmem), klaśnięcie z werblem na 2 i 4, trapowe hi-haty z przebiegami 32-kami i triolami, perkusja VSCO (wielki bęben, kongi, tumba, klawesy, kłody, kowadło), melodii prawie brak (ciemny akord-tło). Skrypt: `tools/audio/heavy_pulse.py`. Jeszcze nigdzie niepodpięty (np. rajd, napięcie, boss).
    - [ ] Podmiana okrzyku (**przypominać autorowi co jakiś czas**): nagrać własne „iiihaaa” i wstawić jako `D:/Audio/Sessions/BossRodeo/fx/yeehaw.wav` (plus `_low`, `_short`), potem `python tools/audio/boss_rodeo.py`.
    - [ ] Autor: przesłuchać „Star Rodeo” i powiedzieć, co zmienić (tempo, instrumenty, długość, czy grać też w bazie).
    - [ ] Eksport gry: dodać `audio/sfx/*.json` do filtra plików nie-zasobów w ustawieniach eksportu (inaczej wybór dźwięków nie trafi do builda).
- [x] **Playtest M1** (2026-11-20, kuzyn): podoba się, za mało rzeczy do zobaczenia (patrz „Teraz”).

## M2. Mini-wyprawa: czy decyzja o ewakuacji daje napięcie?

**Test etapu:** tester waha się, czy zostać jeszcze chwilę, i potrafi powiedzieć dlaczego.

- [x] Ekran przygotowania przy drzwiach wyprawy: wybór Snapperów i Voidberry z magazynu, plecak 10 miejsc, przycisk "Przeczekaj cykl" (stara atrapa).
- [x] Obszar wyprawy poza bazą: `scenes/levels/expedition_meadow.tscn` "Dzika łąka" (ręcznie zrobiona; generowanie losowe później).
- [x] Znajdźki: losowo 11 z 16 miejsc: nasiona (3 gatunki), kryształy, rzadka próbka "Lśniący mech".
- [x] Dzikie krzewy Voidberry: owoce zjada się na miejscu (+25 Kondycji).
- [x] Akcja skanu (Q): zapisuje odkrycie w `GameState` od razu, więc zostaje nawet po porażce (pełna baza danych w M3).
- [x] Drapieżnik Thornback: śpi w legowisku i atakuje tylko, gdy podejdziesz bliżej niż 3.5 m (R3-7). Od Przebudzenia 50 patroluje, przy 100 poluje wszędzie. Ogłuszony albo złapany ucieka, nie ginie.
- [x] Licznik **Przebudzenia** (`N1`): ok. 0.35/s, +2 za zwykłe znalezisko, +12 za rzadkie. Progi: 25 (komunikat), 50 (pogoda + patrol), 75 (gęstsza burza), 100.
- [x] Pogoda na progach 50 i 75 jest tylko klimatem, bez obrażeń (R3-8).
- [x] Próg 100, "planeta się broni": 90 s odliczania, burza zabiera 1 Kondycji/s.
- [x] **Kondycja** (zdrowie): pasek w HUD, spada od ugryzień (15) i burzy. Leczenie: dzikie owoce, Voidberry z plecaka.
- [x] Ogłuszacz (LPM, slot 1): promień do 14 m, ogłusza na 3 s, ładowanie 1.2 s, nie zabija.
- [x] **Rzucane nasiono Snappera** (slot 2): wyrasta w 1.5 s, łapie drapieżnika na 4 s, potem więdnie. Znika po wyprawie.
- [x] Ewakuacja: E przy lądowisku i 5 s na nim (zejście przerywa). Rakietowe Pnącze (`N2`) przetestować w M4.
- [x] Porażka = Kondycja 0 albo koniec odliczania z progu 100. Kapsuła ratunkowa zabiera farmera do bazy. Cały plecak przepada (także wyposażenie), odkrycia zostają. Zamknięcie gry w trakcie wyprawy = porażka.
- [x] 1 tymczasowe ulepszenie na wyprawę (losowo Turbo-buty albo Moduł witalności), w ryzykownym miejscu.
- [x] Powrót do bazy rozlicza 1 cykl (także po porażce), rośliny rosną, raport wyprawy w powiadomieniach.
- [x] Testy: `tests/test_expedition.tscn` (18 sprawdzeń: świat, drapieżnik, ogłuszenie, pułapka, burza, porażka, ewakuacja, powrót do bazy).
- [ ] Strojenie liczb po playteście: tempo Przebudzenia, siła ugryzienia, rozmiar plecaka.
- [ ] **Playtest M2:** sprawdzić test etapu (wpis do `docs/playtest-m2.md`).

## M3. Baza, obrona i trwały postęp: czy gracz wie, po co wraca?

**Test etapu:** po powrocie tester sam wybiera, co ulepszyć, i rozumie, jak to pomoże na następnej wyprawie. Po najeździe potrafi powiedzieć, dlaczego obronił albo stracił uprawy, i przed kolejną wyprawą sam dosadza rośliny obronne.

**Baza pod presją (nowe w wersji 2), część 1 zrobiona:**
- [x] **Uwaga planety** (0-100, globalna, trwała): +10 za Lśniący mech i +1 za kryształ wywiezione z udanej wyprawy, −5 po skromnej wyprawie albo porażce. Od 50 najazdy są częstsze i większe. Widać ją w HUD, na ekranie wyprawy i w raporcie (zawsze z powodem).
- [x] Najazd fauny w trakcie cyklu (Rój Chrupików), rozstrzygany automatycznie (`scripts/farm/raid.gd`). **Niepokój fauny** rośnie co cykl (szybciej przy wysokiej Uwadze), przy 100 jest najazd. Pierwszy najazd po 3 cyklach. HUD pokazuje, za ile cykli następny.
- [x] Obrona to promień wokół obrońcy i pojemność na najazd: dojrzały Snapper (3 m, 2 szkodniki), **Boomshroom** (4. gatunek, 4.5 m, 3). Słupki płotu usunięte z gry 2026-12-27 (decyzja autora); stary zapis wczytuje się bez nich.
- [x] Boomshroom w bazie odrzuca gracza, który podejdzie za blisko. Na wyprawie rzucony (slot 4) robi puff i ogłusza wszystko w 4 m.
- [x] Przegonione Chrupiki zostawiają **nawóz** (slot 6: natychmiast +1 cykl wzrostu). Ślady najazdu (kupki nawozu, ogryzki) widać w bazie do następnego cyklu.
- [x] **Rytuał powrotu** (`W3`): kamera na lądowisko, kapsuła opada z płomieniem i osiada. Potem panel raportu z sekcjami Wyprawa / Planeta / Farma / Najazd. Ten sam panel po "Przeczekaj cykl".
- [x] Zasada: najazd nigdy nie niszczy więcej niż połowy upraw. Najgorzej: utracone etapy wzrostu i część kiełków.
- [x] Testy: `tests/test_base_defense.tscn` (59 sprawdzeń: reguły najazdu, Uwaga, warsztat, nawóz, stary zapis z płotem, najazd na farmie, rytuał powrotu i raport) + Boomshroom w `test_expedition`.
- [ ] Strojenie po playteście: tempo Niepokoju, liczba Chrupików, zasięgi obrońców, Uwaga za łupy.

**Postęp:**

- [x] Skaner: skan działa na rośliny (dzikie krzewy, nasiona), stworzenia (Thornback, Pyłkowiec, Chrupik), minerały i próbki (kryształy, mech, Mgliste źródło).
- [x] Baza danych (`scripts/data/codex.gd`): 11 wpisów po 3 fakty, każdy fakt odkrywa inna akcja: skan, hodowla, zbiór, jedzenie, ogłuszenie, pułapka, puff, podniesienie, warsztat, obrona w najeździe. Komputer w chatce (E) pokazuje znane fakty, podpowiedzi do brakujących i procent kompletności. Nowy fakt = powiadomienie w HUD.
- [x] Podstawowy crafting: stół warsztatowy obok chatki + 4 receptury (słupki płotu, usunięte 2026-12-27; Duża konewka 8 porcji, Większy plecak +3, Ogłuszacz Mk2). Ulepszenia są trwałe i zapisywane.
- [x] Kuchnia ekspedycyjna (`E2`), na ekranie przygotowania jedno danie przed wyjściem:
  - Sałatka z Voidberry: +25 maks. Kondycji.
  - Kryształowa herbatka: Przebudzenie o 25% wolniej.
  - Pyłkowe ciastka: +20% szybkości.
  - Mgielny napar: Przebudzenie o połowę wolniej.
  Składniki schodzą z magazynu przy wyjściu.
- [x] Kolejne stworzenia: **Pyłkowiec** (latający zapylacz, ucieka przed graczem, ogłuszony gubi pyłek do ciastek) i stadko **Chrupików** (roślinożercy, od Przebudzenia 25 objadają dzikie krzewy; to te same Chrupiki, które najeżdżają farmę).
- [x] +2 gatunki roślin (razem 5): Boomshroom i Mgielnik (nasiono-zagadka).
- [x] 3 widoczne mutacje upraw, losowane przy dojrzewaniu (12%, a po nawozie 30%):
  - Złota: złote liście, +1 plonu.
  - Olbrzymia: większa, +2 plonu.
  - Świecąca: świeci, +1 nasiono.
  Mutacja jest zapisywana.
- [x] Poziom 2 łąki: odblokowany po odkryciu 6 z 9 wpisów poziomu 1. Wybór poziomu przy drzwiach wyprawy. Poziom 2 ma gęstą mgłę, Przebudzenie od 10, +2 znajdźki, Mgliste źródło i nasiono Mgielnika.
- [x] Nasiono-zagadka **Mgielnik** (`R3`) jest tylko na poziomie 2. Kiełkuje wyłącznie po podlaniu wodą z Mglistego źródła (E przy źródle, 1 porcja = 1 miejsce w plecaku); nawóz i zwykła woda go nie budzą. Potem rośnie normalnie i daje Mgielny owoc do naparu.
- [x] Testy: `tests/test_progress.tscn` (49 sprawdzeń: baza danych i odblokowanie poziomu 2, kuchnia, mutacje, Mgielnik, Pyłkowiec i Chrupiki, poziom 2, panel bazy danych).
- [ ] Strojenie po playteście: próg poziomu 2, szanse mutacji, siła dań, tempo objadania krzewów przez Chrupiki.
- [ ] *Opcjonalnie, jeśli starczy sił:* zlecenia z niekompletnych wpisów (`N5`), robot-botanik komentujący wpisy (`T4`), nazywanie gatunków przy pierwszym spotkaniu (`W4`).

Pomysły z puli wciągnięte do MVP: `N1`, `E2`, `R3`, uproszczony `E1` (Snapper, Boomshroom), `W3` (+ opcjonalnie `N5`, `T4`, `W4`). Reszta MVP to zakres z bazy wiedzy, sekcja 17.

**➡ Po M3: MVP gotowe** (zakres zrobiony 2026-11-11; brakuje playtestu i strojenia). Odpowiedzieć na 6 pytań z bazy wiedzy (sekcja 17.2) i zapisać wnioski w `docs/playtest-mvp.md`.

## M3+. Sterowanie, siatka i plecak (zrobione 2026-11-12, przed grafiką)

- [x] Sadzenie i budowanie na siatce 1×1 m: podgląd pola (zielone/czerwone) z kratkami dookoła. Każda roślina i budowla zajmuje jedno pole. Stare zapisy trafiają na siatkę same.
- [x] Sterowanie jak w RoR2: Ctrl włącza bieg (gaśnie, gdy stoisz albo strzelasz), Shift robi dash (odnowienie 2 s). Stan dasha widać w HUD.
- [x] Na wyprawie LPM używa przedmiotu z paska (pistolet z serią, jedzenie), a PPM drugiej ręki (rzucane nasiona). R zmienia rzucany przedmiot.
- [x] **Pistolet** (zamiast ogłuszacza): 10 obrażeń co 0.28 s, zasięg 30 m; Mk2 z warsztatu (3 kryształy + 2 kolce) daje 15 co 0.2 s.
  - Thornback ma 80 zdrowia. Postrzelony budzi się i atakuje, poniżej 25% ucieka, przy 0 pada i zostawia kolce. Zabicie dodaje +8 Przebudzenia.
  - Pyłkowiec (10 zdrowia) trafiony spada i gubi pyłek.
  - Chrupik (20 zdrowia) trafiony ucieka w panice, zabity zostawia nawóz.
- [x] **Plecak** na wyprawie (Tab): siatka przedmiotów z opisami, druga ręka (przeciągnij nasiono albo kliknij je dwa razy), wyrzucanie (PPM = 1 sztuka, kosz = cały stos). Wyrzucone leży na ziemi i nie podnosi ponownie Przebudzenia. Gra toczy się dalej przy otwartym plecaku.
- [x] Magazyn w bazie zostaje, ekran przygotowania dalej pakuje plecak.
- [x] Testy: `tests/test_controls.tscn` (35 sprawdzeń).
- [ ] Ręczny test sterowania: czucie dasha i serii, czytelność plecaka.

## 🖌️ Nowy styl gry: bajkowy film z siłą Raymana 2 (decyzja autora z 2026-12-22, finalna)

Zasady i kadry wzorcowe: [docs/Styl_graficzny.md](docs/Styl_graficzny.md). W grze jest jeszcze stary wygląd.

- [x] Wybór stylu: cztery rundy szkiców, mieszanka zaakceptowana (`art/source/look_frames/`).
- [ ] Jeden mały kawałek w samej grze, z ruchem, nocą i jednym wrogiem (bagno, plan zaakceptowany 2026-12-22: [docs/Wspolny_wyglad_plan.md](docs/Wspolny_wyglad_plan.md)).
- [ ] Decyzje po tym kawałku: które obecne modele zostają, co z autoloadem `Stylize`, interfejs.
- [ ] Przejście reszty krain w kolejności autora: farma → łąka → Grzybowy Las → Frost Peaks. Każda kraina po przejściu na nowy styl kończy się sprzątaniem: agent usuwa stare, już niepotrzebne modele, shadery, skrypty i zrzuty swojej krainy (zasady: [docs/Styl_graficzny.md](docs/Styl_graficzny.md), „Sprzątanie po starym wyglądzie”).
- [ ] Sześć nowych krain: dopasować wygląd szkiców do nowego stylu, zanim cokolwiek trafi do gry (wstrzymane przez autora 2026-12-22 do pierwszego kawałka w nowym stylu).

## 🎨 Grafika i klimat: co jest już w grze (stary wygląd)

> To historia i opis techniki, a nie wskazówki do wyglądu. Zaakceptowane tu kolory, modele i style sprzed 2026-12-22 zastępuje [docs/Styl_graficzny.md](docs/Styl_graficzny.md).

Każdy krok kończy się renderem do akceptacji. Potem grafika robiona na bieżąco: każda nowa rzecz w grze najpierw dostaje szkic do akceptacji, a dopiero potem model.

- [x] **1. Dokończenie modeli** (zamknięte 2026-11-13):
  - [x] stworzenia (2026-11-12, `art/source/creatures.blend`, `art/models/creatures/`): Thornback ze szkieletem i animacjami Sleep/Idle/Walk/Run/Attack/Stunned; Pollenbug (skrzydła trzepoczą w kodzie) i Muncher (podskoki w kodzie),
  - [x] budynki (2026-11-12, `art/source/buildings.blend`, `art/models/buildings/`, szkice w `art/source/sketches/`): chatka (blaszany barak z drewnianym frontem, gankiem, latarnią i anteną), warsztat, drzwi wyprawy (pierścień z portalem i kryształami, konsola), kapsuła z lądowiskiem (właz otwiera się po lądowaniu), słupek płotu, lądowisko ewakuacji z masztem,
  - [x] natura (2026-11-13, `art/source/nature.blend`, `art/models/nature/`): spiralna sosna, drzewo-grzyb, nowe drzewo-latarnia (świecące bańki pod noc), głaz z mchem i kryształami, stos kamieni, Mgliste źródło, legowisko Thornbacka, staw w bazie, góry z kryształami,
  - [x] znajdźki (2026-11-13, `art/source/pickups.blend`, `art/models/pickups/`): nasiono w łupinie (kolor z rośliny), kępa kryształów, świecący mech, pyłek, kolec Thornbacka, worek nawozu, fiolka mglistej wody, kiść voidberry, owoc Mgielnika, artefakt (klejnot nad cokołem z runami),
  - [x] gracz: hełm astronauty (pomysł autora, wybrany wariant A, 2026-11-13): szklana bańka, słomkowy kapelusz na jej czubku, kołnierz i rurka do plecaka; hełm noszony zawsze. Kopia modelu sprzed hełmu: `art/source/player_before_helmet.blend`.
  - [x] generowane pokrzywione drzewa (2026-11-13): `scripts/fx/tree_generator.gd` (4 gatunki: sękacz, wierzba z pnączami, parasol, straszydło ze świecącymi końcówkami; każde drzewo z innego ziarna). `TreeScatter` rozsiewa je przy starcie poziomu (baza 34 na obrzeżach, łąka 46), omija obiekty i strefy, drzewa mają kolizję pnia. Siatki trafiają do pamięci podręcznej `user://tree_cache/` (zmiana kształtu = podbić `TreeGenerator.VERSION`). Szkice: `art/source/sketches/trees_gen*.png`.
  - [x] obce drzewa z prawdziwymi liśćmi (2026-11-26, zastępują stare w bazie i na łące): `scripts/fx/alien_tree.gd` + `alien_tree_meshes.gd`, shadery `art/materials/flora_leaf.gdshader` (kształt liścia liczony z UV, bez tekstur: szeroki z żyłkami, pierzasty, wstęga z koralikami, wachlarz, macki, kryształ; wiatr, prześwit, nocne świecenie) i `flora_bark.gdshader` (bruzdy, pierścienie, świecące żyłki). 5 gatunków z ziarna: Lanternwood (kopuła + świecące lampiony), Ribbon Weeper (płacząca, falujące wstęgi), Spiral Frond (skręcony pień, rozeta liści i pastorały), Prism Fan (piętra opalizujących wachlarzy i kryształy), Anemone (krępy koral z kępami macek). 3 poziomy szczegółów z jednego szkieletu (dalej mniej, ale większych liści), pamięć podręczna przez `ProcGen` (zmiana kształtu = podbić `AlienTree.VERSION`), drzewa na wzgórzach za mapą (HillTrees) też nowe, noc z `DayNight.apply()`, faza wiatru z pozycji drzewa (bez zmiennych na egzemplarz). Laboratorium `tests/tree_lab.tscn`, szkice `trees_gen3_*.png`, zrzuty z gry `tests/_tree_shots.tscn` → `trees_ingame_*.png` (60 kl./s na GTX 1050).
    - [ ] dalej: kolonizacja przestrzeni dla koron, mniej „ziemska” Spiral Frond i czytelniejsze piętra Prism Fan, impostory dla bardzo dalekich drzew.
  - [x] hierarchia ziaren (2026-11-26, `scripts/world/seeds.gd`): `GameState.world_seed` + `runs_started` w zapisie, `RunState.seed` / `biome`; poziom → system → obiekt przez hasz nazw. Przepięte: TreeScatter, PropScatter, Bioluminescence, TerrainRing, stadka łąki, tereny lasu i bagien (dotąd losowe przy każdej wyprawie) i wszystkie ich podsystemy (dotąd kolejne liczby z RNG terenu). Baza i łąka różnią się teraz między światami.
  - [x] wspólny szkielet generatorów `ProcGen` + `GenMeshes` (2026-11-26, `scripts/world/`): rodzaj → generator, 3 LOD, pamięć `user://gen_cache` (limit 400 plików, sprzątanie starych wersji; stara `tree_cache` usunięta, było 1,8 GB), noc dla wszystkich generatorów z `DayNight`.
  - [x] nowe generatory w grze (2026-11-27, szkice `art/source/sketches/gen_*.png`, `tests/tree_lab.tscn -- props`): skały `RockGen` (głazy z warstwami, mchem i kryształami; iglice ze stosu bloków z czapą; gniazda kryształów), drzewa-grzyby `MushroomGen` (5 kształtów kapelusza, świecące blaszki, nitki, młode grzybki), krzewy `puffbush` / `fernclump` / `tendrilbush` (AlienTree). Sceny `scenes/levels/props/rock.tscn`, `rock_stack.tscn`, `tree_mushroom.tscn` i nowa `crystal_cluster.tscn` to teraz `GenProp` (`scripts/world/gen_prop.gd`): kształt z puli 24 wariantów rodzaju, wariant wybiera ziarno poziomu i pozycja, kolizja z wymiarów; działa w rozsiewach i w obiektach postawionych ręcznie. RockScatter ma też gniazda kryształów, nowe `ShrubScatter` (baza 1200, łąka 2400 krzaków, bez kolizji, 2 poziomy szczegółów). Bioluminescencja: pod generowanymi grzybami światło na wysokości kapelusza, bez starego płaskiego dysku. Wczytywanie z pamięci: baza 2,7 s, łąka 3,0 s (pamięć obiektów i materiałów w RAM), 60 kl./s.
    - [x] detale lasu i bagien z generatora (2026-11-27, `scripts/world/detail_gen.gd`): 25 rodzajów, każdy w 6 wariantach, w konwencji modeli z Blendera (nazwy materiałów ForestProps / MarshProps, kolor liniowy i maska świecenia w wierzchołkach, U od nasady do brzegu), więc shadery lasu i bagna (ruch, falowanie, pulsowanie) działają bez zmian. Las: paprocie (z pastorałami i świecącym koralikiem), paproć drzewiasta, krzewy z bulwami, czernidłaki ze świecącym brzegiem, korale, świecące wachlarze na ziemi i ścianach, kędzierzawe rozety, boczniaki, głazy z mchem, kłody z hubami i przecięciem, martwe pnie-brzozy. Bagno: kępy turzycy (zielone, rude, suche), trzciny z pałkami, lilie (z kwiatem), wrzosy, kolana pni w wodzie, kłody z hubami. `ForestProps.mesh(model, wariant)` / `MarshProps.mesh(...)` oddają siatkę z generatora (`use_model` = true: stary model), ForestDetails i MarshDetails dają 2 warianty na kawałek mapy. Porównanie: `tests/tree_lab.tscn -- details` → `details_*.png` (tył: modele, przód: warianty). Las 2,8 s / bagno 1,9 s wczytywania, 54–62 kl./s.
    - [x] drzewa bagienne z generatora (2026-11-27, `DetailGen`): Blackroot a/b/c (8 / 14 / 20 m: rozszerzona podstawa, przypory korzeni, złamany postrzępiony wierzchołek, konary, część złamanych, brody mchu świecące na końcach, turkusowe huby, porosty i nalot glonów przy wodzie) i wierzby Weeping Mire a/b (11 / 14 m: pochylony pień, 6-8 konarów do kopuły, 560-700 zwisających pasm, część z kroplą miodu), wymiary jak w modelach, więc zwisanie pasm w shaderze (hang_top / hang_len) pasuje. 6 wariantów każdego. Szkic `details_5_marsh_trees_*.png`, w grze `trees_ingame_14/15_marsh_trees_*.png`.
    - [x] reszta modeli z generatora (2026-11-27, szkice `rest_*.png`, `tests/tree_lab.tscn -- rest`): spiralna sosna `spiral_pine` (forma „cone”: skręcony pień, 11-14 okółków spiralnie, konar opada i podnosi koniec, płaskie pierzaste gałązki i boczne gałązki, kryształowy grot, świecące koraliki) zamiast `tree_pine_painted.glb` i drzewo-latarnia `lantern_parasol` (forma „parasol”: pień łukiem w pasy, parasol z żeber opadających na brzegu, 8-13 jajowatych lampionów bursztynowych i ciepło białych) zamiast `tree_lantern_painted.glb`; `tree_cone.tscn` / `tree_lantern.tscn` to teraz `GenProp` (kolizja przesunięta pod pochylony pień: `GenMeshes.collider_offset`). Lampiony wszystkich drzew mają shader wahadła `art/materials/flora_pod.gdshader` (łodyżka i bańka bujają się razem, każda w swoim rytmie, kolor w wierzchołkach). Kora: naprawione pierścienie (wcześniej zaciemniały prawie cały pień i nocą świecił), `ring_width`, `canopy_glow` = udawane światło lampionów na górze pnia. Shelfcap z `DetailGen` (blat płaski pod kolizję schodów, strefy przyrostu, wałek, świecący spód z blaszkami, młode półeczki pod spodem, 6 wariantów na zmianę), kępy na ścianach jaskiń w 6 wariantach zamiast jednego. Koszt: sosna 29,5k / 8k / 1,2k trójkątów (najdalszy z 3 poziomów LOD bez konarów, z daleka zasłaniają je igły), drzewo-latarnia 8k / 2,9k / 0,8k. W grze (`tests/_tree_shots.tscn`, nowe kadry `4b_base_lantern_night`, `16/17_forest_shelves_*`, `18_forest_cave_night`): baza 2,9 s, łąka 3,0 s wczytywania z pamięci podręcznej (pierwsze uruchomienie dłużej: generuje warianty), 59–61 kl./s, las 55–59, jaskinia 49.
    - [x] góry z generatora (2026-11-28, zamiast `mountain.glb`; szkice `mountains_*.png`, `tests/tree_lab.tscn -- mountains`): `MountainGen` (`scripts/world/mountain_gen.gd`), 4 gatunki po 8 wariantów: tarasowy szczyt (piętra z nawisami, świecąca szczelina pod nawisem, żleby, szczyty poboczne, kryształowa czapa), grań kryształowych iglic (zęby, kryształy 10-40 m), łuk / kamienny pierścień (wnętrze świeci jak portal), muszla (świderek ze świecącą spiralą albo amonit z szwami). Shader `art/materials/mountain.gdshader`: warstwy po wysokości świata (te same na całym paśmie), wypukłość z pochodnych, mech na płaskim, nocą fala świecenia; mgłę liczy sam (`FOG`), nocą rzadszą, bo czarna mgła nocy zjadłaby świecenie. Ruch: kłęby mgły u podnóża (karty mgły obracane do kamery, `mountain_mist.gdshader`), chmury soczewkowe nad szczytami, puls kryształów. Rozmieszczenie: `MountainRange` (`scripts/world/mountain_range.gd`, węzeł `Mountains`) z `Seeds.system("mountains")`: pasmo bliższe i dalsze z przerwami, 2 punkty orientacyjne frontem do środka, przypinanie ręczne metadaną `kind`; baza 290 / 390 m, łąka 390 / 480 m. Koszt: 10,5-14,3 tys. trójkątów na górę, pasmo 11 gór 145 tys. (+1,7 tys. mgła i chmury), bez cieni; pasmo z dysku 29 ms, pierwsze uruchomienie generuje pulę ok. 2,3 s. W grze (`_tree_shots`, nowe kadry `20_base_horizon*`, `21_meadow_horizon*`): 60 kl./s, wczytanie baza 3,2-4,0 s, łąka 4,3-5,5 s. Pomiar z górami i bez (`_tree_shots -- mountains=off`, na przemian): różnica w granicach szumu (±0,2 s), łąka ok. 5 s także bez gór, więc to nie góry.
    - [x] góry w Grzybowym Lesie i na Bagnach Mgieł (2026-11-28; szkice `mountains_7_forest*`, `mountains_8_marsh*`, arkusze `mountains_9_forest_sheet.png` / `mountains_9_marsh_sheet.png`, `tests/tree_lab.tscn -- mountains only=forest,marsh`; w grze `trees_ingame_22_forest_horizon*` z areny, `23_marsh_horizon*` ze szczytu Kościanego Kurhanu): węzeł `Mountains` w obu scenach z własnym kluczem ziarna (`mountains_forest`, `mountains_marsh`, więc inny horyzont niż w bazie). `MountainRange` bierze wysokość z każdego terenu z `height_at` (poza siatką ±256 m liczy dalej wał brzegu: las +45 m, bagno +16 m, który zasłania pustkę pod górami); pasma: las 300 / 400 m; bagno jedno pasmo na 360 m (5 miejsc, średnio 3,5 góry) i punkty orientacyjne na ok. 385-400 m. Mgła gór w dzień `day_fog`: las 0,004 zamiast 0,020 (w prześwitach kapeluszy widać piętra i kryształy, przy mgle lasu byłyby płaskimi wycinankami), bagno 0,0065 zamiast 0,009 (blade, ale czytelne); nocą `night_fog`: las 0,0024, bagno 0,0035. Gatunki i palety bez zmian (muszle pasują do kości bagna, tarasy do pięter kapeluszy, kolory zjada mgła). Wydajność (GTX 1050, 1920 × 1080, `_marsh_bench -- quick`, który teraz mierzy też góry): na bagnie góry kosztowały ok. 2,9 ms GPU, prawie wszystko w shaderze skały; teraz drobny detal (ziarno, odcienie, plamy mchu, żyłki, iskry) jest liczony tylko tam, gdzie widać go przez mgłę (`detail_fog`, domyślnie 0,8, bagno 0,68; półki warstw zostają), a kłęby mgły w pełnej mgle się nie rysują. Pomiar dostał stały świat (wcześniej losował układ gór przy każdym uruchomieniu, stąd część szumu) i koszt każdego pasma osobno: w dzień dalsze pasmo bagna (2 góry) prawie nic nie kosztowało, bo chowa się za bliższym, nocą do 1,7 ms, więc na bagnie go nie ma (`far_count = 0`; dalszą warstwą są punkty orientacyjne). Bliższe pasmo przerzedzone (7 → 5 miejsc, 330 → 360 m; powierzchnia gór na ekranie średnio -35% na 20 światach, rozmiar gór bez zmian, żeby nie chowały się za wałem). Teraz góry na bagnie: 0,3-0,7 ms, w najgorszym ujęciu 1,7 ms (było 0,8-4,0 ms, nocą 3,0 ms); najsłabsze ujęcie 60 kl./s zamiast 52. Nocny horyzont bagna jest przez to rzadszy (zwykle 1-2 świecące góry w kadrze). W lesie bez mierzalnej różnicy (kapelusze zasłaniają góry). Wczytywanie bez zmian (ok. 3 s, rozrzut od kompilacji shaderów).
  - [ ] uprawy farmy (2026-12-13):
    - [x] **Gotowe 3 gatunki.** Voidberry (mięsisty krzak, faliste liście z żyłkami, zwinięte pędy, kiście ciemnych jagód z jarzącymi się drobinkami), Crystal Bloom (rozeta sukulenta z kryształkami, okrągłe liście przy ziemi, łodyga z węzłami, trzy piętra płatków wokół kępy kryształów) i nowy Snapper w wariancie A „dzwon”.
    - [x] **Snapper „dzwon”.** Pierwszy szkic z paszczą i plamkami jak oczy odrzucony. Teraz łodyga w pastorał, zwisająca korona sześciu pazurów z wabikiem na nitce. Gra rozchyla pazury (`PlantVisuals.CLAW_OPEN`), korona wychyla się do gracza jak wahadło, a przy chwycie zamyka się w klatkę i szarpie w dół (`Plant._snap_claws`, także pułapka na wyprawach `TrapPlant`).
    - [x] **Pliki.**
      - Szkice: `tools/blender/farm_plants_sketch.py` (`art/source/sketches/farm_plants_1..5_*.png`).
      - Modele do gry z tych samych funkcji w trybie `GAME` (bez wygładzania, rzadsza siatka): `tools/blender/farm_plants.py`.
      - Kolor w wierzchołkach, Godot włącza go w `PlantVisuals.VERTEX_COLOR_CROPS`.
    - [x] **Koszt.** Etap dojrzały: Voidberry 18 tys. trójkątów, Crystal Bloom 8,9 tys., Snapper 4,5 tys. Dalekie wersje generuje import Godota.
    - [x] **W grze.** Kadr `tests/_farm_shots.tscn` (rząd roślin, podlewanie, wzrost, chwyt Snappera) i arkusz `farm_plants_6_ingame.png`.
    - [x] Shadery farmy (2026-12-12, research w [docs/Shadery_research.md](docs/Shadery_research.md)):
      - Wspólne parametry globalne `night` / `wind_dir` / `wind_strength` w `art/materials/common.gdshaderinc` (`ShaderGlobals`), kontrakt w `tests/test_shaders.gd`.
      - Krążek gleby `plant_soil.gdshader`: pęka u spragnionych, woda wsiąka od łodygi, złoty pierścień dojrzałości.
      - Ciepła krawędź dojrzałej rośliny `plant_ripe.gdshader`, spragnione rośliny opadają.
    - [x] Odginanie roślin i odciski stóp (2026-12-19, wygląd zaakceptowany, szkic `trail_3_footprints.png`, zrzuty `tests/_trail_shots.tscn`):
      - Trawa i krzaki odchylają się od gracza, w miejscach kroków trawa leży i się podnosi.
      - `TrailMap`: każdy krok to losowo pokrzywiony owal, gaśnie w 10 s; w lesie grzybnia mieni się w nim na czerwono, na śniegu chłodny dołek. Ciągła smuga na 90 s odrzucona.
      - Pomysły na potem: błoto i woda bagna, ślady stworzeń, paprocie lasu i turzyce bagna.
    - [x] Odchudzenie farmy i łąki (2026-12-19, w grze, pomiar `tests/_farm_bench.tscn`; czyste góry zaakceptowane: `mountains_10_clean.png`). GPU na GTX 1050 w 1080p, wszystkie kadry: 12,8-16,0 → 11,5-12,8 ms:
      - Odbicia i światło nieba na raty (`DayNight`, kostka 128, `INCREMENTAL`): -1,7-1,9 ms w każdym biomie z niebem z `DayNight`.
      - Poświata bez filtra dwusześciennego (`environment/glow/upscale_mode=0` w project.godot): ok. -0,45 ms w całej grze.
      - Góry: szum z tekstury 3D (`NoiseLattice`, `noise_lattice.gdshaderinc`) zamiast haszy z sin(): do -0,8 ms; półki warstw bez błyszczących kresek.
      - Co jeszcze kosztuje: cienie słońca 1,5-2,7 ms, teren 1,4-2,1, poświata ok. 1,4, drzewa 0,9-2,5. Prostsze cienie dają ok. 0,3 ms w większości kadrów, więc zostają jak są.
    - [x] Chmury i cienie chmur na farmie, łące i w menu (2026-12-19, wybrany styl `ribbons`; szkice `cloud_1_styles.png`, `cloud_2_shadows.png`, `cloud_3_menu.png`, zrzuty i pomiar `tests/_cloud_shots.tscn`):
      - `Clouds` (`scripts/fx/clouds.gd`, tworzy je `DayNight`): styl `ribbons` (różowe wstęgi); `puffy` i `opal` zostają w `STYLES` na inne biomy; cień to jeden prostokąt na ekranie z bufora głębi (`cloud_shadow.gdshader`), bez map cieni i zmian w materiałach; nocą i w burzy wyłączony.
      - Ustawienia: `Shadows` (cienie wszystkich świateł, w każdym biomie) i `Cloud shadows` (`Display`).
      - Przy okazji: świecące plamy mchu (`bioluminescence.gd`) nie rysują już w dzień jasnych kwadratów na ziemi.
    - [x] Lód z głębią i śnieg w Szczytach (2026-12-19, wygląd zaakceptowany razem z robotami, szkice `ice_1_day.png`, `ice_2_night.png`, `ice_3_robots.png`, zrzuty i pomiar `tests/_ice_shots.tscn`):
      - `ice_depth.gdshaderinc`: pęknięcia, pęcherze i ciemny rdzeń przesuwają się pod powierzchnią; w części lodu zatopione kawałki robotów (`relics` w `peaks_floor.gdshader`, 0 wyłącza).
      - Śnieg mniej prześwietlony, łaty szronu, iskry: złote w dzień, zielone i fioletowe nocą.
      - Koszt na GTX 1050 w 1080p (mediana GPU, przed → po): lód pod nogami ok. 11 → 13,3-13,8 ms, strumień 12,3 → 13,4, bryła lodu 10,7 → 12,0, śnieg ok. +0,5 ms. Mieści się w 16,7 ms.
    - [ ] Walka (2026-12-19, plan i wybory: [docs/Walka_plan.md](docs/Walka_plan.md)):
      - [x] Arena testowa `scenes/levels/combat_lab.tscn` (4 dashe, 4 skoki, 6 broni, 4 zasady walki, suwaki), test `combat`. Zwykła gra bez zmian.
      - [x] Błysk trafienia i rozpad ciała na arenie (`scripts/combat/hit_fx.gd`, szkic `combat_1_hit_dissolve.png`).
      - [ ] Akceptacja błysku i rozpadu, potem wszystkie stworzenia poza bagnem; shadery rozpadu kompilować na ekranie wczytywania (za pierwszym razem ok. 6 s na gatunek).
      - [x] Snajperka Longshot na arenie: luneta na PPM, świecące czułe punkty.
      - [x] Kolejka do ataku i wyraźne zapowiedzi na arenie (zasady Attack Queue i Clear Tells).
      - [ ] **Zasada: każdy nowy wróg ma mały czuły punkt** (zwykła broń ×2, snajperka ×3): [docs/Wrogowie_zasady.md](docs/Wrogowie_zasady.md). Na arenie gotowe, zostaje reszta stworzeń i zwykła gra.
      - [ ] Wybór wariantów ruchu, broni i zasad po ręcznych testach.
      - [ ] Wzory na skórze pokazujące stan stworzenia.
      - Zaorana łata z prostym brzegiem usunięta z bazy.
    - [x] **Druga partia (2026-12-18, szkice `farm_plants_7_close2*.png`, w grze `farm_plants_8_ingame2.png`):**
      - Boomshroom: pękata purchawka z jarzącymi się szwami, otworami, pochwą i pierścieniem, bez oczu. Węzeł `Cap` jak dawniej, Cluster Shroom pożycza ten model.
      - Mistbloom: wstęgowe liście, przezroczyste pęcherze z żebrami, świecący owoc, krople w węźle `Orbs`.
      - Moonpetal: liście-serca, kwiat = perła objęta trzema sierpami, świeci nocą.
      - Glade Bloom: pierwszy model, liście-wachlarze, złote pompony pyłku.
      - Dojrzałe 4–8,5 tys. trójkątów.
      - Honeybell zostaje przy dzisiejszym modelu (już szczegółowy, propozycja zmieniała mało).
    - [ ] Do przejrzenia: uprawy Szczytów (Heater Bloom, Thermal Pepper, Snowglass Lily) i ewentualnie osobny wygląd Cluster Shrooma.
  - [x] test bagien niestabilny na losowych mapach (2026-11-28): `tests/test_marsh.tscn` na stałym ziarnie świata (inna mapa: `-- seed=N`), układ mapy na wielu ziarnach: `tests/test_marsh_seeds.tscn` (200/200 map). Test: gracz przenoszony w trakcie dashu wracał z kępy do wody (pijawki), ryk bossa mijał spadającego gracza (potem ×2 w oczy zabijało bossa przed fazą 2), kępa pod graczem, czapla w łęgu. Generator: dosiewanie olbrzymów (3 zamiast 4 na ok. 1 mapie na 100), korzeń-most mijał koniec odnogi albo przeskakiwał wąski kanał, pnie przy arenie stały na śladach wleczenia (44 na 100 map).
- [x] **2. Dzień i noc** (zasady ustalone 2026-11-13, opis w `Design_Zywa_Planeta.md`, sekcja "Pora doby"):
  - [x] zegar w czasie rzeczywistym: doba trwa 10 minut, płynie w bazie i na wyprawie, zapisuje się w grze; zegar w HUD; F8 przesuwa czas o 2 godziny (debug),
  - [x] niebo, słońce po łuku, świt i zmierzch, ciemna noc z gwiazdami i dwoma księżycami (biały i mały fioletowy); burza i mgła poziomu 2 nakładają się na porę doby (`scripts/fx/day_night.gd`),
  - [x] bajkowa paleta dnia, wariant C (2026-12-12, `scripts/fx/color_grade.gd`): nasycone niebo z wąskim ciepłym pasem horyzontu i jasnoniebieskim środkiem (`sky_shape`), rzadsza i bardziej kolorowa mgła, cieplejsze i mocniejsze słońce, nasycenie i kontrast, LUT 3D (żywsze zielenie, indygo w cieniach, złoto w światłach, cienie nigdy czarne), mocniejszy bloom, fioletowa winieta. Działa tylko za dnia (klucz `grade` w palecie, w nocy, o świcie i zmierzchu 0), w lesie bez zmiany nieba. Mroźne Szczyty bez gradacji do czasu szkicu (`DayNight.storybook`).
  - [x] latarka na hełmie: snop światła tam, gdzie patrzy gracz, włącza się o zmierzchu,
  - [x] nocne znajdźki (2026-11-13, `art/source/night.blend`): Księżycowy kwiat (nasiono Moonpetal; w bazie rośnie i świeci tylko nocą, plon Moon Petal do Moon Tea), Świecące grzybki (Glow Spores), Odłamek spadającej gwiazdy (rzadki, Starfall Shard). 5 na wyprawę, widoczne i do podniesienia tylko nocą,
  - [x] nocne stworzenia: Świetlik-ćma (leci do latarki i krąży wokół gracza, trafiona gubi Lumen Dust) i Meduzowiec (dryfuje, macki parzą z bliska, zestrzelony daje Lumen Dust). Pyłkowce nocą śpią. Thornback bez zmian (będzie przerobiony),
  - [x] warsztat: Bright Lamp (2 Lumen Dust, 2 Glow Spores, 1 Starfall Shard) = latarka dalej i szerzej; 5 nowych wpisów w bazie danych.
- [x] **3. Bioluminescencja** (2026-11-13, `scripts/fx/bioluminescence.gd`, szkice `art/source/sketches/biolum_*.png`): kępy trawy kołyszące się na wietrze ze świecącymi czubkami (w dzień zwykła trawa), plamy świecącego mchu (turkus, zieleń, fiolet), świetliki i zarodniki w powietrzu, drzewa-grzyby świecące od spodu na niebiesko, świecące ślady stóp gracza (gasną po 4 s). Wszystko świeci tylko nocą; baza ma wolny środek z farmą.
- [ ] **4. Tekstury:** malowane, według [docs/Styl_graficzny.md](docs/Styl_graficzny.md): duże spokojne plamy farby. Poniżej to, co zrobiono w starym wyglądzie:
  - [x] teren (2026-11-13, `art/materials/`): baza = malowana łąka (miękkie plamy trzech zieleni, pociągnięcia pędzla, kwiatki), łąka wyprawy = obca ziemia (turkus z fioletowymi łachami i kryształkami), pole uprawne z bruzdami. Liczone w shaderze z bezszwowego szumu, bez plików tekstur,
  - [x] stary styl wszystkich modeli, do zastąpienia (2026-11-13, autoload `Stylize`): cel-shading (ostre tony światła, jasna krawędź) + miękkie plamy farby. Działa na każdy model automatycznie; świecenie, mutacje i obwódki bez zmian,
  - [ ] ręcznie malowane tekstury z TextureCraft (serwer MCP w `.mcp.json`; projekty `.tcraft` i tekstury w `art/source/texturecraft/`):
    - [x] skała i stos kamieni (2026-11-13; potem zastąpione generatorem i usunięte),
    - [x] chatka, drzewo-grzyb, legowisko (2026-11-13, w grze: `hut_painted.glb`, `den_painted.glb`; drzewo-grzyb zastąpił generator),
    - [x] warsztat, drzwi wyprawy, kapsuła, słupek płotu, latarnia ewakuacji, sosna, drzewo-latarnia (2026-11-14, w grze jako `*_painted.glb`),
    - [ ] reszta (rośliny, stworzenia, gracz, znajdźki): dopiero po pierwszym kawałku w nowym stylu.
    - Przepis v2 (zachowuje węzły modelu, np. Capsule/Hatch): `tc_prep2` robi UV na modelu z gry, TextureCraft maluje całość jednym skryptem z linii poleceń (`texturecraft-cli batch`), `tc_rebuild2` podmienia materiały.
    - Przepis: Blender (w tle) łączy części i robi czyste UV na materiał, TextureCraft wypala mapy i maluje warstwami (kolor bazowy z szumem, ciemne wnęki, jasne krawędzie; na kamieniach bez krawędzi, bo przy rzadkiej siatce wychodzi z nich krata), Blender składa model z teksturami. Materiały świecące zostają bez zmian. Podgląd 3D w TextureCraft wywraca serwer, więc wyniki ogląda się w Godocie.
- [ ] **5. Styl UI** (plansze w FigCraft, 2026-11-14; wybrany styl A "Field Notebook": kremowe karty z brązową ramką, twardy cień jak naklejka, pomarańczowe akcenty, font Lato w `art/fonts/`; plansze `art/source/sketches/ui_style_*.png`, pliki `art/source/ui/*.figcraft`):
  - [x] HUD bazy i wyprawy (`scripts/ui/notebook_theme.gd`): karta z zegarem i cyklem, podpowiedź z klawiszem w znaczku, powiadomienia na kartach, kwadratowe sloty z kolorową ikoną i ilością (nazwa wybranego nad paskiem), paski zdrowia i Przebudzenia, druga ręka, licznik plecaka,
  - [x] ikony przedmiotów (`art/ui/icons/`, renderowane w Godocie z modeli znajdziek skryptem `tests/_make_icons.tscn`; nowy przedmiot = dopisać go tam i uruchomić w oknie): w pasku narzędzi i w plecaku,
  - [x] menu główne (`scenes/menu.tscn`, ekran startowy): nocna dolina z bioluminescencją w tle, logo, Continue / New Game (przy zapisie trzeba kliknąć dwa razy) / Quit,
  - [x] okna w stylu notesu (wspólny motyw `NotebookTheme.theme()`): baza danych, warsztat, przygotowanie wyprawy, raport, plecak; wysokość okien według treści,
  - [x] baza danych jako ekran komputera (zakładki Plants / Creatures / Minerals, lista z ikonami i kropkami postępu, karta wpisu z faktami i podpowiedziami) i warsztat jako drzewko ulepszeń (karty z ikoną i stanem Craft / Owned / Missing, linie pokazują kolejność rozwoju, bez blokowania) (2026-11-14).
  - Montserrat (nagłówki z planszy) nie jest dostępny jako plik; w grze nagłówki są pogrubionym Lato. Montserrat można dołożyć później (darmowa licencja OFL).

## UI: angielski, mniej tekstu, obwódki (zrobione 2026-11-12)

- [x] Wszystkie napisy w grze po angielsku (nazwy, podpowiedzi, okna, baza danych). Dokumenty zostają po polsku.
- [x] Mniej tekstu:
  - HUD bazy to tylko „Cycle N / Raid in N cycles”; magazyn pod przytrzymanym Tab.
  - Na wyprawie paski Health i Awakening oraz licznik plecaka.
  - Podpowiedzi typu „[E] Harvest”, najwyżej 4 krótkie powiadomienia naraz.
  - Dash pokazuje się tylko podczas ładowania.
- [x] Żółta obwódka (`scripts/fx/outline.gd`) na obiekcie, z którym można teraz coś zrobić: dojrzała albo spragniona roślina, słupek, warsztat, komputer, drzwi, staw, znajdźki, krzewy, źródło, lądowisko.
- [x] Celownik na ziemi pod rośliną liczy się jako celowanie w roślinę.
- [x] Ekran wczytywania (2026-11-28, szkic `art/source/sketches/loading_1..5`): przy zmianie poziomu (menu → baza, baza ↔ wyprawa, pauza → menu) pikselowa roślinka rośnie na unoszącej się grudce wśród gwiazd, pod nią nazwa celu; gdy poziom gotowy, zakwita i ekran znika, a kapsuła w bazie ląduje dopiero po nim (`LevelLoader.go(scena, nazwa)`). Plik sceny wczytuje się kawałkami na wątku głównym (zależności po kolei, klatka co ~30 ms), bo `load_threaded_request` z `main.tscn` wywraca Godota 4.7.2. Budowę świata w `_ready` podtrzymują wymuszone klatki (`RenderingServer.force_draw` przy dodawanych węzłach), ok. 9 kl./s; najdłuższe przerwy 0,3–0,6 s to pojedyncze ciężkie generatory, które kiedyś można rozbić na klatki.
- [x] Co zajmuje wczytywanie (2026-11-29, `tests/_load_profile.tscn`): przejście baza → łąka ok. 6,2 s = pliki 2,6 s (raz na sesję gry: kompilacja skryptów lasu i bagna wciąganych przez odwołania po typie, np. `TrapPlant` → `BogmawElder` ok. 0,5 s, `ExpeditionInteraction` → `HammerCap`, `ForestCreature`, `DeepSpot`; legowisko `den_painted.glb` z 15 teksturami bez kompresji ok. 0,6 s; plik sceny 0,5 s) + budowa świata 2,6 s (co wizytę: `_ready` wyprawy 0,6, trawa `Bioluminescence` 0,6 (280 tys. źdźbeł), krzaki 0,3, teren 0,3, drzewa 0,3–0,4) + pierwsza klatka 0,6 s. Druga wizyta 3,6 s. Góry 0,01 s. Zrobione: modele znajdziek oraz stworów lasu i bagna wczytywane przy pierwszym użyciu zamiast `preload` (ok. −0,15 s, mniej pamięci na łące); wspólne skrypty (`ExpeditionInteraction`, `TrapPlant`, `BoomPlant`) rozpoznają stworzenia, Sporekiny i miejsca wydobycia lasu i bagna po grupach, nie po klasie (graf: `python tools/gd_deps.py .`): łąka kompiluje 63 skrypty zamiast 75, pliki 2,1 s zamiast 2,66 s, razem ok. −0,5 s przy pierwszej wyprawie. Sprawdzone bez zysku: trawa przez gotowy bufor MultiMesh (wąskim gardłem jest 1,4 mln losowań, nie wywołania silnika).
  - [ ] Dalej (szacunki): trawa jako gotowe kępy ~30 źdźbeł (−0,4 s łąka, −0,2 s baza, co wizytę; inne rozłożenie źdźbeł), `_ready` wyprawy do rozbicia na pomiar (0,6 s), teren: rzadsza siatka za grzbietem (−0,15 s na poziom), tekstury legowiska skompresowane na kartę (−0,3 s przy pierwszej wizycie), pierwsza klatka 0,6 s do zbadania.

## Danger zamiast Przebudzenia i Uwagi planety (2026-12-27)

Decyzje autora i liczby: [docs/Danger_plan.md](docs/Danger_plan.md). Starsze wpisy o Przebudzeniu, burzy i Uwadze planety w tym pliku opisują stan sprzed tej zmiany.

- [x] Co 5 minut wyprawy Danger rośnie o 1 poziom, a wrogowie zadają o 15% więcej obrażeń (dodawane, bez limitu). Dwie stałe w `run_state.gd`: `DANGER_LEVEL_SECONDS`, `DANGER_DAMAGE_STEP`.
- [x] Danger rośnie tylko z czasem. Zbieranie, zabijanie i bossowie go nie podnoszą; każda wyprawa zaczyna od zera.
- [x] Koniec burzy i limitu czasu na wyprawie. Reżyser wrogów ma stałe tempo.
- [x] Walka z bossem trzyma poziom ze swojego początku; po odejściu dalej niż 60 m na 10 s ustala się od nowa.
- [x] Danger 1: Thornback patroluje, Munchery objadają krzewy. Danger 2: Thornback poluje wszędzie.
- [x] Crystal Tea, Moon Tea i Mist Brew spowalniają Danger.
- [x] Uwaga planety usunięta. Najazd to zawsze 3 Munchery: pierwszy po 3 cyklach, następne co 7.
- [x] Prosty wskaźnik na HUD (szkic `danger_2_bar.jpg`); interfejs będzie jeszcze zmieniany.
- [ ] Po graniu dostroić długość poziomu i procent. Krótkie wyprawy mogą być za łatwe.
- [ ] Sprawdzić chwyt Bogmawa: bez wyrywania się zabija z pełnego zdrowia od 25. minuty.

---

## M4. Żywa planeta v1

**Test etapu:** tester po 2-3 wyprawach potrafi powiedzieć, **dlaczego** dolina się zmieniła, i raz celowo próbuje ją rozchwiać albo ustabilizować dla konkretnej nagrody. Przynajmniej raz rezygnuje z rzadkiego łupu, bo boi się o bazę.

**Baza pod presją v1:**
- [ ] Zagrożenia planety dla bazy: burza i meteoryt (meteoryt zostawia minerały i szansę na mutację).
- [ ] Obrona przed planetą: osłony nad grządkami, piorunochron z Crystal Bloom.
- [ ] Prognoza przed wyprawą (`N4`): "w tym cyklu: rój szkodników / burza". Decyzja, co dosadzić przed wyjściem.
- [ ] Najazd na żywo przy powrocie (najwyżej co 3-4 cykle): kapsuła ląduje w środku ataku, 60-90 s obrony.
- ~~Nowe progi Uwagi planety~~: nieaktualne, Uwaga usunięta 2026-12-27.

**Żywa planeta:**

- [ ] **Równowaga** biomu (`K1`): jedna wartość -100..+100 dla Zielonej doliny, wspólna dla wszystkich poziomów.
- [ ] 4 wejścia: nadmierne zbieranie jednego gatunku (−), wydobycie (−), sadzenie rodzimych roślin w terenie (+), dokarmianie (+). Farma w bazie się nie liczy.
- [ ] Pole "biom bazowy" w `PlantData` (rodzimy = biom bazowy to ten biom; odmiany gracza dalej rodzime).
- [ ] 3 progi: ≤-50 agresywny wariant drapieżnika + start od Przebudzenia 25 · neutralny · ≥+50 mniej agresywnych spawnów.
- [ ] Nagroda ≤-50: Cierniowa Voidberry (próbka z dzikiej odmiany → owoc lepiej leczy, kolce chronią ją i sąsiednie grządki podczas najazdów roślinożerców).
- [ ] Nagroda ≥+50: Lumen-mól (dokarmiony idzie do bazy, zwiększa plon farmy).
- [ ] Dwa zablokowane wpisy w bazie danych z podpowiedzią, gdzie szukać obu nagród.
- [ ] Reakcja poniżej progów: przetrzebienie rośliny-żywiciela → jej zapylacz odlatuje do końca cyklu.
- [ ] Nasadzenia w terenie nie są zapisywane w scenie, liczy się tylko efekt na Równowagę.
- [ ] Limit ±30 Równowagi na wyprawę + malejące zwroty każdego wejścia.
- [ ] Hamulec: dryf w stronę 0 z obu stron o kilka punktów na cykl.
- [ ] Dziennik biomu po wyprawie, zawsze z liczbami: "Zebrałeś 40 Voidberry → Pollenbugi odleciały, Równowaga −15".
- ~~Pozostałe progi Przebudzenia~~: nieaktualne, zastąpił je Danger (2026-12-27).
- [ ] Skaner "Sieć życia" (`K2` / `W1`): świat przygasa, świecące nici zależności, każdy typ relacji w innym kolorze.
- [ ] Stworzenia reagują na Równowagę (inne zachowanie albo inne warianty).
- [ ] Test: Rakietowe Pnącze (`N2`) zamiast punktu ewakuacji. Zostawić to, co lepsze w playteście.
- [ ] Zdziczałe ziemskie uprawy (`T1`): 2 gatunki w dolinie z fragmentem historii w bazie danych.

## M5. Drugi biom: Grzybowy las

**Test etapu:** tester sam zauważa ślady tajemnicy i bez podpowiedzi szuka kolejnych.

- [ ] Nowa scena biomu z własnym nastrojem, florą i fauną.
  - [x] Szkic etapu 1 (2026-11-20, zaakceptowany wstępnie): [docs/Grzybowy_Las_szkic.md](docs/Grzybowy_Las_szkic.md), rendery `art/source/sketches/mushroom_*.png` + GIF pulsu grzybni. Olbrzymie Towercapy (półmrok), Bellcapy, nowe Shelfcapy na klifach (świecący spód, wspinaczka), Glowcapy, pulsująca grzybnia. Autor: nitki grzybni mają być **jeszcze cieńsze**.
  - [x] **Las testowy w grze** (2026-11-20): na ekranie wyprawy wybór „Mushroom Forest (test)” (`scenes/levels/expedition_mushroom.tscn`, `scripts/expedition/mushroom_expedition.gd`).
    - Teren losowany przy każdej wyprawie (`scripts/fx/forest_terrain.gd`, shader `art/materials/forest_floor.gdshader`): pagórki i grzbiety, miejscami tarasy z uskokami, 7 dołów ze stromymi ścianami i jedną rampą, kręty kanion przez całą mapę (strome ściany ok. 13 m, wejścia rampami na końcach), płaskie lądowisko. Kolizja `HeightMapShape3D`, ładowanie poniżej 1 s.
    - Grzyby z brył wg szkicu (`scripts/fx/forest_mushrooms.gd`, MultiMesh): 110 Towercapów, 110 Bellcapów, kępki Glowcapów; trzony z kolizją. Półmrok: `DayNight.canopy` (słabsze słońce i światło otoczenia, fioletowa mgła).
    - **Hammer Cap** w kanionie (`scripts/expedition/hammer_cap.gd`, bryły zamiast modelu): w rytmie podnosi kapelusz (spód świeci na bursztynowo) i uderza; fala trafia tylko gracza na ziemi (skok ją przeskakuje), pod kapeluszem boli mocniej. Pistolet przerywa zamach, Boomshroom ogłusza. Nie da się go zabić. Ulepszenie leży w środku kanionu.
    - Test: `tests/test_forest.tscn` (24 sprawdzenia).
    - [x] **Modele otoczenia i nowy Hammer Cap** (2026-11-20, uwagi autora: "mapa pusta", zdjęcia świecących grzybów, "niech się wszystko porusza"):
      - Blender: `tools/blender/forest_props.py` → `art/models/forest/*.glb`, źródło `art/source/forest_props.blend`, arkusz `art/source/sketches/forest_props_*.png`. 15 modeli: świecące zielone wachlarze (ścienne x2, naziemne), kędzierzawa rozeta, boczniaki z pomarańczowo świecącymi blaszkami, czernidłaki x2 (ciemne, świecący fioletowy brzeg), grzyb koralowy (świecące końcówki), paprocie x2 (z pastorałami), krzew z bulwami, głazy z mchem x2, kłoda z grzybami, martwy pień z piętrami boczniaków.
      - Godot: wspólny shader `art/materials/forest_prop.gdshader` (kolor z wierzchołków, blaszki i świecenie z UV, **ruch**: kołysanie, falowanie brzegów, pulsowanie, każdy egzemplarz w swoim rytmie), loader `scripts/fx/forest_props.gd`, rozsiew `scripts/fx/forest_details.gd` (ok. 2300 sztuk: ziemia, ściany kanionu i dołów, trzony olbrzymów; MultiMesh w kawałkach 48 m, znikają za 110 m; kłody, pnie i duże głazy z kolizją). Olbrzymy: brzegi kapeluszy falują, blaszki pulsują, Glowcapy migoczą.
      - **Hammer Cap** od nowa: korzeń wrośnięty w ścianę kanionu, trzon wychodzi ze ściany i zagina się w górę; atak: odchyla się (bursztynowe ostrzeżenie) i uderza kapeluszem w dno kanionu, fala od miejsca uderzenia.
      - Wydajność: ok. 60 kl./s (z synchronizacją), las ładuje się ok. 1 s.
    - [ ] Wpis Hammer Capa w bazie danych.
  - [ ] **Etap 1 do końca** (plan: [docs/Grzybowy_Las_etap1.md](docs/Grzybowy_Las_etap1.md), szkice `art/source/sketches/stage1_*.png` z `tools/blender/stage1_sketch.py`, czekają na akceptację): reżyser przeciwników poza polem widzenia (jak Risk of Rain 2) z kokonami z grzybni, Sporebat, Spore Tick, Rotling, Rot Thornback, grzybnia, zarodniki, Shelfcapy, jaskinie, wioska Sporekinów z handlem, halucynacje, Słoneczna Polana z Rot Shepherdem (Lantern Moth, Glade Bloom), arena i The Puffking (Cluster Shroom), Spore Mask, Mushroom Log, Mycelium Fiber, Fungicide, Spore Pod na łące jako wejście do lasu.
    - [x] **Krok 1: reżyser + kokony + Sporebat + Rotling** (2026-11-20, szkice zaakceptowane):
      - `scripts/expedition/spawn_director.gd`: punkty 0,6/s × (1 + Przebudzenie/50), x2 w burzy; grupy kupowane za punkty (Sporebat 4/szt., 3–5; Rotling 6/szt., 2–4); spawn 25–45 m od gracza, **poza kamerą** (stożek widzenia + promień na zasłonięcie); max 12 naraz; dalej niż 90 m wracają do grzybni (połowa punktów wraca); pierwsze 20 s bez spawnu; bezpieczne strefy (`add_safe_zone`, na wioskę i Polanę); zabicie +2 Przebudzenia.
      - `spore_cocoon.gd`: kokon z grzybni wyrasta, drży, po 1,5 s pęka (dźwięk z kierunku).
      - `forest_creature.gd` (baza: trafienia, ogłuszenie Boomshroomem, Snapper, śmierć → **Mycelium Fiber**), `sporebat.gd` (krąży, zapowiada nurkowanie piskiem i rozbłyskiem blaszek, nurkuje 8 obrażeń, ginie od 1 strzału, ogłuszony spada), `rotling.gd` (zarażony Muncher z naroślami, biegnie 4,2 m/s, gryzie 10, 3 strzały, przy śmierci chmura zarodników).
      - Modele: `tools/blender/forest_creatures.py` → `art/models/forest/sporebat.glb` (skrzydła machają w kodzie), `cocoon.glb`, `rot_growths.glb`, `mycelium_fiber.glb`.
      - Test: `tests/test_forest.tscn` +12 sprawdzeń (spawn poza kamerą, kokon, ugryzienie, nurkowanie, drop, Przebudzenie, powrót do grzybni, zakup grupy).
      - Do zrobienia przy kroku 7: wpisy w bazie danych (Sporebat, Rotling, Mycelium Fiber), zastosowanie Mycelium Fiber w warsztacie (Spore Mask w kroku 4).
    - [x] **Krok 2: świat** (2026-11-21):
      - Teren (`forest_terrain.gd`): losuje też arenę bossa (płaska niecka ≥ 100 m od lądowiska), 3 jaskinie (pierwsza = Grota Zarodników) z równą podłogą i 14 serc grzybni; nic nie rośnie w jaskiniach, na arenie ani przy wejściach.
      - **Grzybnia** w shaderze ziemi (`art/materials/mycelium.gdshaderinc`, szum liczony w shaderze): cieniutkie nitki o stałej grubości w pikselach, w plamach i gęsto przy sercach; z serc co jakiś czas rozchodzi się fala światła; przy arenie nitki grubieją w sznury (droga do bossa). Nitki mogą być jeszcze cieńsze (`width_m` w `mycelium_threads`).
      - **Zarodniki pod kapeluszami** (`forest_spores.gd`): drobne cząsteczki pod 14 najbliższymi olbrzymami, każda z innym czasem życia, gasną w miarę opadania.
      - **Shelfcapy** (`forest_shelves.gd`, kształt z `DetailGen` „shelfcap”, dawniej `shelfcap.glb`): schody z półek (co 1,15 m) na ścianach kanionu i 3 dołów, z kolizją.
      - **Jaskinie** (`forest_caves.gd`, shader `cave_wall.gdshader`): kopiec z grubą ścianą i łukowym wejściem; w środku ciemno, na ścianach plamy cieniutkiej, pulsującej grzybni, świecące grzybki, kępy grzybów, drobne zarodniki; znajdźki w głębi. **Grota Zarodników**: fioletowa, gęsta grzybnia i zarodniki, strefa `spore_fog` (halucynacje w kroku 3), najlepsze znajdźki (2x Glowmoss, Starfall Shard).
      - Test: +12 sprawdzeń w `tests/test_forest.tscn`. Zrzuty: `art/source/sketches/forest_ingame_9..14_*.png`.
    - [x] **Krok 3: Spore Tick, Rot Thornback, halucynacje** (2026-11-21):
      - `spore_tick.gd` (model `spore_tick.glb`): chodzi też po stromych ścianach, z 6 m skacze na gracza (6 obrażeń + dawka zarodników), 2 strzały, przy śmierci fioletowy puff.
      - `rot_thornback.gd`: zarażony Thornback z naroślami; z 4–14 m grzebie łapą (0,8 s) i szarżuje prosto (18 obrażeń + odrzut), potem dyszy; 7 strzałów, przy śmierci chmura zarodników, 2x Mycelium Fiber.
      - Reżyser: nowe grupy Spore Tick (5/szt., 1–3) i Rot Thornback (14).
      - `hallucination.gd`: ukryty licznik (mgła Groty Zarodników ok. 0,11/s, trafienie Ticka +0,25, opada 0,06/s poza mgłą; Spore Mask = ulepszenie `spore_mask` chroni). Od 0,3 obraz faluje i kolory płyną (nakładka na ekran), od 0,6 do 4 fałszywych znajdziek (fioletowe, migoczą, bez cienia, przy podniesieniu „Not real”), przy pełnym do 3 fantomów (Rotling, Tick, Rot Thornback; nie ranią, rozwiewają się po strzale). `stage` przygotowany na kolejne etapy.
      - Grzybnia jeszcze cieńsza (poniżej piksela nitka słabnie zamiast grubieć). Przed wejściem do jaskiń płaski podjazd.
      - Test: +18 sprawdzeń w `tests/test_forest.tscn`. Zrzuty: `forest_ingame_15..18_*.png`.
    - [x] **Krok 4: wioska Sporekinów, handel, Spore Mask, Mushroom Log, Fungicide** (2026-11-21):
      - Teren losuje wioskę (równy plac r = 20 m, 45–150 m od lądowiska, z dala od areny, kanionu i jaskiń); bezpieczna strefa reżysera (też lądowisko).
      - `sporekin_village.gd`: 5 chatek na palach w kręgu (wejściem do placu, z kolizją), kładka między dwiema, ognisko ze światłem, 6 lampionów, 4 Sporekinów i handlarz z lampionem. `sporekin.gd`: kołysze się, odwraca do gracza, dymki z emocjami (! ? ♪ ♥ ~ :)).
      - Handel (`scripts/data/trades.gd`, okno `scripts/ui/trade_panel.gd`, E przy handlarzu): płaci się z plecaka. Plan Spore Mask (2 kryształy), plan Fungicide (2 Mycelium Fiber), Mushroom Log (3 włókna + 1 Glow Spores), 2 nasiona Boomshrooma (1 Glow Spores), Glowmoss (4 włókna). Plany to wiedza: zostają też po porażce.
      - Warsztat: **Spore Mask** (3 Mycelium Fiber + 2 Glow Spores, ulepszenie: koniec halucynacji) i **Fungicide ×2** (2 włókna + kryształ); oba wymagają planu od Sporekinów. Nowy rząd kart w drzewku.
      - **Mushroom Log** w bazie (`scripts/farm/mushroom_log.gd`, klawisz 0 na pasku): stawiany na polu siatki, co cykl rośnie grzyb (max 3, bez wody), E zbiera (Mushroom) albo zabiera pustą kłodę; w zapisie budowli. Kuchnia: **Mushroom Stew** (2 grzyby): halucynacje rosną o połowę wolniej.
      - Ikony: mycelium_fiber, mushroom_log, mushroom, fungicide, spore_mask (`tests/_make_icons.tscn`).
      - Testy: +17 w `tests/test_forest.tscn` (wioska, strefa, handel, plany, okno, maska) i +8 w `tests/test_machines.tscn` (Mushroom Log, zapis, zbiór, gulasz). Testy stworzeń chodzą na placu wioski (losowe przeszkody psuły szarże). Zrzuty: `forest_ingame_19..22_*.png`.
      - Fungicide nie ma jeszcze zastosowania: plaga grzybowa w bazie to osobny punkt M5.
    - [x] **Krok 5: Słoneczna Polana i Rot Shepherd** (2026-11-21):
      - Teren losuje Polanę (r = 16 m, z dala od lądowiska, areny, wioski i jaskiń); nad nią nie rosną olbrzymy, więc wpada słońce.
      - `forest_glade.gd`: słońce przez dziurę w kapeluszach (tylko w dzień), delikatna smuga, 7000 źdźbeł trawy kołyszących się na wietrze, kwiaty w kilku kolorach, motyle; shader ziemi: zielona łąka, brzegi zjada brunatna zgnilizna (`glade_rot`), która po walce się cofa.
      - **Rot Shepherd** (`rot_shepherd.gd`, model `rot_shepherd.glb` 1,35x): śpi i pasie uśpione stado 3 Rotlingów (`Rotling.dormant`), wejście na Polanę go budzi (pasek zdrowia na HUD: `ExpeditionHud.show_boss`). Faza 1: trzyma dystans ok. 9 m, z bliska bije kosturem (14 + odrzut), co 7 s przywołuje kokon z 2 Rotlingami (max 5 w stadzie). Faza 2 (poniżej 50%): co 6,5 s unosi kostur (1,2 s, zarodnia jasno świeci; trafienie wtedy = 3x obrażenia i ogłuszenie 2,5 s), potem pierścień zgnilizny do 14 m (15 obrażeń na ziemi, skok przeskakuje). 320 HP, Snapper go nie trzyma, Boomshroom ogłusza na połowę czasu.
      - Nagrody: Polana oczyszczona i bezpieczna, 3 nasiona **Glade Bloom** (nowy gatunek do bazy: plon Pollen, do Pollen Cookies; na razie kształt z kodu), 3 Mycelium Fiber, towarzysz **Lantern Moth** na stałe (`lantern_moth.gd`: krąży nad graczem i świeci, mocniej nocą, na każdej wyprawie), +10 Przebudzenia.
      - Test: +16 sprawdzeń w `tests/test_forest.tscn`. Zrzuty: `forest_ingame_23..26_*.png`.
      - Do zrobienia: model 3D Glade Bloom (szkic), Pollinator Hive w bazie (kwiaty przyciągają zapylacze).
    - [x] **Krok 6: arena i The Puffking** (2026-11-21):
      - **The Puffking** (`puffking.gd`, model `puffking.glb`: zębata paszcza, świecące szparki oczu, korona małych purchawek): śpi na środku areny (droga: grubiejąca grzybnia), budzi się po wejściu na arenę. 600 HP.
        - Faza 1: przysiada (0,7 s ostrzeżenia) i toczy się na gracza 2 razy (22 obrażeń + mocny odrzut, nie wyjeżdża z areny), potem otwory rozbłyskują (1 s, trafienia 2x) i wydmuchuje chmurę zarodników na 7,5 m (7/s + halucynacje; maska chroni tylko od halucynacji).
        - Faza 2 (połowa): pęka na 3 **Pufflingi** (`mini_puff.gd`, model `mini_puff.glb`): gonią gracza i wybuchają przy dotyku (18 + odrzut); zestrzelone też wybuchają i ranią sąsiednie purchawki (zwabianie na siebie).
        - Pasek bossa liczy obie fazy; w walce reżyser nie dosyła stworzeń (`SpawnDirector.boss_pause`). Snapper nie trzyma, Boomshroom ogłusza krótko.
      - Wygrana: 3 nasiona **Cluster Shroom** (nowy gatunek i rzucane nasiono: wybuch + 3 mniejsze bomby dookoła; w bazie rośnie jak Boomshroom), 5 Mycelium Fiber, ulepszenie `forest_stage2` (ekran wyprawy: „Forest II coming soon”), +15 Przebudzenia, **latarnia ewakuacji przylatuje na arenę**.
      - Test: +18 sprawdzeń w `tests/test_forest.tscn`. Zrzuty: `forest_ingame_27..31_*.png`.
    - [x] **Krok 7: wejście do lasu i baza danych** (2026-11-21):
      - **Spore Pod** (model `spore_pod.glb`, ikona): na Meadow II przy Mglistym źródle (`SPORE_POD_POSITION`); zeskanowanie albo podniesienie odkrywa Grzybowy Las (`GameState.forest_unlocked()`, ulepszenie `forest_access`, komunikat „Mushroom Forest discovered”). Odstępstwo od planu: pod leży cały czas, nie tylko nocą (łatwiej trafić do lasu).
      - Ekran wyprawy: przycisk „Mushroom Forest” (bez „(test)”) zablokowany, dopóki las nie jest odkryty; podpowiedź „find a Spore Pod on Meadow II”. **W buildzie debug (uruchomienie z edytora) las jest zawsze dostępny** do testów; w eksporcie już nie.
      - Baza danych: 12 wpisów lasu (`"forest": true`: Sporebat, Rotling, Spore Tick, Rot Thornback, Hammer Cap, Sporekin, Rot Shepherd, The Puffking, Mycelium Fiber, Glade Bloom, Cluster Shroom, Mushroom Log) i Spore Pod (Meadow II). Wpisy lasu nie liczą się do odblokowania Meadow II, są „???” do odkrycia lasu, a kompletność liczy je po odkryciu. Nowe akcje faktów: kill (pokonanie), bite (ugryzienie Ticka), wave (fala Hammer Capa), visit (wioska), trade, place, cook (Mushroom Stew), boom (Cluster Shroom).
      - Testy: +7 w `tests/test_forest.tscn`, +6 w `tests/test_progress.tscn`.
  - [x] **Etap 1 Grzybowego Lasu skończony** (kroki 1–7). Następnie: playtest autora; potem szkic modelu Glade Bloom, Pollinator Hive, plaga grzybowa w bazie (Fungicide), etap 2 „Zalewane Głębie”.
    - [ ] Jaskinie (osobne bryły, mapa wysokości ich nie zrobi), półki Shelfcap na ścianach kanionu, grzybnia shaderem na ziemi, zarodniki pod kapeluszami.
- [ ] Zarodniki jako warunek środowiskowy (widoczność, wzrost).
- [ ] Grzybnia widoczna na powierzchni, pulsuje przy niskiej Równowadze (`T2`), a przy bardzo niskiej otwiera "oczka", które śledzą gracza (`W5`).
- [ ] **Plaga grzybowa w bazie:** pojawia się dopiero po pierwszej wizycie w lesie ("przywozisz zarodniki na butach"), zaraża uprawy.
- [ ] Obrona przed grzybami: roślina antygrzybowa z lasu, osuszanie gleby albo lampa UV.
- [ ] Gatunek-zwornik lasu (`K5`).
- [ ] Terroir nasion (`R2`): nasiona z lasu dostają lokalną cechę.
- [ ] Pierwsza placówka terenowa + sukcesja (`K4`).
- [ ] Przejście z doliny do lasu odblokowywane technologią lub odkryciem.

## M6. Trzeci biom: Bagna Mgieł (Krąg I)

Opis etapów: [docs/Biomy_etapy.md](docs/Biomy_etapy.md) (sekcja 5). Ten sam sposób pracy co w Grzybowym Lesie: szkic nastroju → bagno testowe w grze → plan rozgrywki etapu 1 ze szkicami → kroki z testami.

- [x] **Szkic etapu 1 „Kraina Pijawek”** (2026-11-21, zaakceptowany wstępnie: „bardzo mi się podoba”; poprawka: mapa powiększona z 200 × 200 m do **400 × 400 m**, kurhan i arena na obrzeżach, sieć kanałów i 7 stawów): [docs/Bagna_Mgiel_szkic.md](docs/Bagna_Mgiel_szkic.md), rendery `art/source/sketches/marsh_*.png` + GIF dryfującej mgły, skrypt `tools/blender/mist_marsh_sketch.py`. Mgła jak koc na wodzie, „czytanie bagna” (kępa / płycizna z rzęsą i trzciną / czarna, gładka głębia), czarne pnie Blackroot z kolanami i brodami mchu, obca wierzba Weeping Mire z miodowymi kroplami, Honeybell, pijawki, Kościany Kurhan (żebra jak u wieloryba, czaszka, sęp), arena Bogmaw Elder (błotne jezioro, ślady wleczenia jako droga do bossa). Przyjęte: mini-biom A (Kurhan).
- [x] **Bagno testowe w grze** (2026-11-21): na ekranie wyprawy „Mist Marsh (test)”, **tylko w buildzie debug** (`ExpeditionPrep.marsh_open()`), bez stworzeń i bossa (`scenes/levels/expedition_marsh.tscn`, `scripts/expedition/marsh_expedition.gd`).
  - Teren losowany przy każdej wyprawie (`scripts/fx/marsh_terrain.gd`, shader `art/materials/marsh_floor.gdshader`): pole gry 400 × 400 m, woda na Y = 0, kępy (ok. 45-50% suchego lądu), płycizny, główny kanał głębokiej wody (-2,8 m) pod losowym kątem, 5 odnóg kończących się stawami i 2 stawy osobno, lądowisko na suchej kępie, Kościany Kurhan (wydłużony, 12 m, 130-175 m od lądowiska), arena (błotne jezioro r = 16 m, misa -1,4 m, brzeg z błota, 110-150 m od lądowiska, w innym kierunku niż kurhan), 3 ślady wleczenia od areny w stronę lądowiska, suchy wał na brzegu mapy. Ładowanie ok. 0,6 s.
  - **Woda** (`marsh_water.gdshader`): jedna nieprzezroczysta płaszczyzna (mętna woda), głębokość z tekstury wysokości terenu. Płycizna brunatna i matowa z rzęsą i kożuchem, drobne zmarszczki; głębia prawie czarna, jak lustro (odbicia SSR). Nocą kożuch świeci glonami (gasną tuż przy brzegu). Błotne jezioro areny: `marsh_mud.gdshader` (kręgi od środka).
  - **Brodzenie i spowolnienie**: w głębi kolizja leży na -1,15 m (farmer brodzi po pierś, nie tonie; widoczne dno zostaje głębokie). Nowe `Player.terrain_multiplier` (niezależne od ulepszeń): płycizna 70%, głębia 45% prędkości.
  - **Mgła-koc**: `FogVolume` z własnym shaderem mgły (`marsh_mist.gdshader`: gęsta do ok. 1 m, wierzch faluje 0,9-2,3 m, plamy dryfują), mgła wolumetryczna w Environment; kolor i poświata wg pory doby. `DayNight.marsh`: mleczna, żółtawozielona mgła w oddali, trochę słabsze słońce.
  - **Modele** (`tools/blender/marsh_props.py` → `art/models/marsh/*.glb`, źródło `marsh_props.blend` usunięte 2026-12-27 za zgodą autora, arkusz `art/source/sketches/marsh_props_*.png`): 23 modele: Blackroot x3 (przypory, złamany wierzchołek, konary z dziesiątkami bród mchu, turkusowe huby), kolana cypryśnika, kłoda, Weeping Mire x2 (640 pasm liści z miodowymi kroplami), kępy turzycy x3 (zielona, z czerwonymi końcami, sucha), trzciny z pałkami, lilie x2, Honeybell, wrzosy x2, żebro, złamane żebro, kręg, czaszka z kłami, drobna kość, obgryzione pnie x2.
  - Shader `marsh_prop.gdshader` (jak w lesie + zwisanie brody mchu po UV, kołysanie pasm wierzby z kroplami po wysokości, lilie bujają się na wodzie), loader `scripts/fx/marsh_props.gd`, rozsiew `scripts/fx/marsh_details.gd` wg wysokości terenu (ok. 7000 sztuk: kępy i dzwonki na suchym, trzciny w płyciźnie, lilie na wodzie, ok. 260 pni Blackroot z kolanami w wodzie, ok. 40 wierzb, kłody; pnie, wierzby i kłody z kolizją). Szkielet olbrzyma i pnie areny: `scripts/fx/marsh_landmarks.gd` (9 par żeber, jedna strona odbita, kapsuły kolizji wzdłuż łuku, kręgi, czaszka). Ogniki (światło nocą) i świetliki przy graczu: `scripts/fx/marsh_lights.gd`.
  - Znajdźki: 45 dziennych + 14 nocnych (25% leży na wodzie w płyciźnie), ulepszenie na szczycie kurhanu, 8 dzikich krzewów.
  - Test: `tests/test_marsh.tscn` (37 sprawdzeń; przechodzi na kolejnych losowych terenach). Zrzuty z gry: `tests/_marsh_shots.tscn` → `art/source/sketches/marsh_ingame_1..7_*.png`.
  - [x] **Wydajność, runda 1** (2026-11-21, pomiar `tests/_marsh_bench.tscn`: czas GPU/CPU klatki w 3 ujęciach, z wyłączaniem po kolei składników). Ograniczeniem jest GPU (procesor 1,5-2,5 ms). Zrobione: połowa trójkątów (tańsze miodowe krople wierzb i brody mchu, 1,35 → 0,7 mln w kadrze), krótsza widoczność drobnych roślin z miękkim zanikaniem, rzadsza roślinność kurhanu, cienie 2 podziały i 45 m, światła ogników wyłączone w dzień, wcześniejsze upraszczanie odległych modeli na bagnie (`mesh_lod_threshold` 2,5, przywracane po wyjściu). Efekt: 17,5-18 ms GPU, ok. 55 kl./s w 1920 × 1080 (kurhan z bliska: było 35 kl./s).
    - Sprawdzone i odrzucone: własne odbicia w shaderze wody zamiast SSR (ten sam koszt, gorszy wygląd), mniej kroków SSR, mniejsza siatka mgły, mapa cieni 2048, prostsze cienie i poświata (różnice poniżej 0,5 ms).
    - [x] **Wygładzanie w całej grze: SMAA zamiast MSAA 4x** (2026-11-21, decyzja autora po zrzutach porównawczych `art/source/sketches/marsh_ingame_*_cmp_*.png`; `project.godot`: `anti_aliasing/quality/screen_space_aa=2`). MSAA 4x kosztowało ok. 3 ms na klatkę, SMAA ok. 0,7 ms; krawędzie prawie bez różnicy, tylko najcieńsze pasma w oddali są lekko poszarpane. Las i baza też na tym zyskują (tam nie mierzone). Bagno: **13,6-14,9 ms GPU, 64-71 kl./s** w 1920 × 1080 we wszystkich 5 ujęciach pomiaru (`tests/_marsh_bench.tscn -- quick`).
    - Odbicia SSR w wodzie zostają (ok. 2,7 ms, ale bez nich głębia traci odbicia drzew).
  - [x] Linia brzegu jest kanciasta tam, gdzie siatka terenu (2 m) przecina wodę: poprawione 2026-11-26 (woda kończy się na gładkiej krzywej głębokości z tekstury wysokości, poszarpanej szumem; pod spodem mokre błoto).
  - [ ] Dźwięki: chlupot kroków w wodzie, tło bagna dzień/noc (zamówione w `docs/Muzyka_zamowienia.md`); dziś gra tło łąki i zwykłe kroki.
  - [ ] Decyzje autora z dokumentu szkicu: pływanie w głębi (dziś brodzenie po pierś), handel na etapie 1, wejście na bagna.
- [x] Plan rozgrywki etapu 1 (2026-11-21): [docs/Bagna_Mgiel_etap1.md](docs/Bagna_Mgiel_etap1.md), szkice `art/source/sketches/marsh_stage1_*.png` (skrypt `tools/blender/marsh_stage1_sketch.py`). Pijawki w płyciźnie jako zasada etapu, reżyser z wynurzaniem z wody, Razorwing, Puffer Frog, Stilt Shoebill, Bog Basilisk, Głębiny z Bog Iron, ~~Przystań Sporekinów~~ (usunięta 2026-11-25), Bonepicker, Bogmaw Elder, nagrody P1, wejście przez Marsh Map.
  - [x] Akceptacja szkiców i planu (2026-11-21, „Akceptuję, zaczynaj”: pytania z końca dokumentu przyjęte z propozycjami z planu).
- [ ] **Olbrzymie drzewa Mire Titan** (poprawka autora 2026-11-25, przed dalszymi krokami etapu 1): kilka drzew 70–95 m, po korzeniach i konarach da się chodzić. Szkic: [docs/Bagna_Mgiel_szkic.md](docs/Bagna_Mgiel_szkic.md) (sekcja Mire Titan), rendery `marsh_3_overview.png`, `marsh_9..12_titan_*.png` (korzenie-mosty nad kanałami, między drzewami i do areny; purpurowe blizny nocą), bryła `tools/blender/marsh_titans.py`.
  - [x] Akceptacja szkicu (2026-11-25, „Akceptuję, do gry”; pytania przyjęte z propozycji: 4–5 drzew, wejście po hubach, bez obrażeń od upadku).
  - [x] **W grze** (2026-11-25): `MarshTerrain._layout_titans` losuje 4–5 olbrzymów (≥ 70 m od siebie, z dala od lądowiska, kurhanu i areny, najwyżej 85 m od kanału) i usypuje wał korzeni wokół pnia. `scripts/fx/marsh_titans.gd`: model z `art/models/marsh/titan_0..2.glb` (3 warianty z `tools/blender/marsh_titan_models.py`, pień z bliznami, konary, huby-schody co 1,0–1,2 m, liście, brody mchu, dziupla) + kolizja z `titan_*.json` (pień: walce, najniższe konary: kapsuły, huby: płaskie walce; spirala hub zaczyna się przy najniższym konarze). Korzenie budowane w grze pod losowy teren: 6–8 rozchodzących się, mosty w poprzek kanałów (do 3 na drzewo, 3–6 m nad wodą), splatające się z sąsiadami (do 150 m), dwa do areny (do 170 m) i korzeń wejściowy pod pierwszą hubę; kolizja z kapsuł, pnącza, purpurowe blizny pulsujące falą (`pulse_travel` w `marsh_prop.gdshader`), nocą mocniej + światło przy pniu. Na korzeniach i konarach bez spowolnienia; rośliny, drzewa i kłody omijają pnie i korzenie (`in_titan`, `near_root`); na konarze każdego olbrzyma rzadka znajdźka. Test: `tests/test_marsh.tscn` (+16 sprawdzeń: mosty nad kanałami, korzenie nie przebijają ziemi, chodzenie po korzeniu i konarze, wejście po hubach, blizny nocą). Zrzuty `art/source/sketches/marsh_ingame_9..12_titan_*.png`.
  - [x] Wydajność (2026-11-25): pierwsza wersja kosztowała 1–2,5 ms GPU (liście ok. 125 tys. ścian na drzewo); po odchudzeniu liści (ok. 50 tys.) i jednym świetle nocnym na drzewo bagno ma **14,0–16,5 ms GPU, 59–69 kl./s** w 6 ujęciach (`tests/_marsh_bench.tscn -- quick`, nowe ujęcie „pod olbrzymem”: 15,5 ms), czyli prawie tyle co bez olbrzymów.
  - [ ] Ewentualnie: pnącza do wspinaczki, przejście po konarach z drzewa na drzewo, ruch liści i brod mocniejszy przy wietrze.
- [ ] Etap 1, kroki po akceptacji (kolejność z dokumentu):
  - [x] Reżyser uogólniony na biomy + wynurzenie z wody + Razorwing, Puffer Frog (2026-11-21). `SpawnDirector` bierze od biomu grupy (`MARSH_PACKS`), sposób pojawienia (`WaterEmergence`: bąble i kręgi na tafli, plusk), filtr miejsc (żaby tylko na kępach, nic w arenie) i podłoże (kępa albo tafla). Razorwing (`razorwing.gd`: krąży nisko, skoki w bok, zawis i atak na wylot, 15 HP), Puffer Frog (`puffer_frog.gd`: susy ku graczowi, z 3 m nadyma się i pęka chmurą `ToxicCloud`, trafiona w nadymaniu pęka od razu, 20 HP). Modele z `tools/blender/marsh_creatures.py`. Przy okazji z kroku 3: **Toxin Gland** (łup 40%, znajdźka z modelem) i wpisy bagna w bazie danych (zablokowane do odkrycia bagna, `GameState.marsh_unlocked()`). Test: `tests/test_marsh.tscn` (+20 sprawdzeń), zrzut `art/source/sketches/marsh_ingame_8_creatures.png`. Dźwięki zastępcze (bulgot, plusk, syk) do podmiany z zamówienia.
  - [x] Pijawki (2026-11-25): `MarshTerrain._layout_leech_beds` losuje 16 łęgów w płyciźnie (-0,5..-0,12 m, ≥ 25 m od siebie, z dala od lądowiska, areny i olbrzymów), `MarshDetails` sadzi wokół gęstą trzcinę i lilie (gdzie trzcina, tam pijawki). `LeechBed` trzyma 5-7 pijawek (`Leech`: garb nad taflą, wicie w shaderze `wriggle`, kilwater w kształcie V), odnawiają się co 40 s; płyną ku nogom farmera w wodzie (3,3 m/s, biegiem da się uciec), nie wychodzą na ląd. `LeechSwarm`: do 5 przyssanych na kościach modelu (golenie, uda, przedramię), każda 0,6 Kondycji/s; odpadają po 3 s na suchym (kępa, korzeń, konar), dash zrzuca jedną, Boomshroom obok zrzuca wszystkie i zabija pijawki w wodzie (grupa `leeches`, `on_boom`). Pierwsze przyssanie: podpowiedź w HUD. Wpis „Leech” w bazie danych (attach, shake, boom). Model `art/models/marsh/leech.glb` (`marsh_creatures.py`). Test: `tests/test_marsh.tscn` (+13 sprawdzeń), zrzut `marsh_ingame_13_leeches.png`. Ochrona `immune` czeka na Waders i Honey Tea (krok 5); dźwięki zastępcze.
  - [x] Stilt Shoebill i Bog Basilisk (2026-11-25). `StiltShoebill` (10 na mapę w płyciźnie, ≥ 20 m od siebie): stoi jak gałąź, kogoś w zasięgu 4 m (gracza albo stworzenie) najpierw zapowiada (cofa głowę 0,45 s), potem dziobie (16, model `shoebill_strike.glb`); nie ginie, strzał go płoszy (sus 22–60 m na inną płyciznę). `BogBasilisk` (od reżysera: 1 sztuka, koszt 14, z wody; 90 Kondycji): biega zygzakiem po wodzie i lądzie, spojrzenie: gdy gracz patrzy na niego (w kadrze, do ok. 30° od środka, do 30 m, bez zasłony) zwalnia do ×0,4 (`Player.slow()`), oczy rozbłyskują; ugryzienie 18; łup Toxin Gland 40%. Podpowiedź w HUD przy pierwszym spojrzeniu. Wpisy w bazie danych (scan/strike/scare, scan/gaze/kill). Modele z `marsh_creatures.py`. Test: `tests/test_marsh.tscn` (+14 sprawdzeń), zrzut `marsh_ingame_14_shoebill_basilisk.png`. Dźwięki zastępcze.
  - [x] Głębiny (2026-11-25): `DeepSpot` (grupa `deep_spot`) w głębokiej wodzie: 6-10 tęczowych kożuchów (`marsh_film.gdshader`: cienkie, tęczowe smugi oleju, powoli wirują, postrzępiony brzeg, nocą lekko się tlą), co najmniej 30 m od siebie, poza korzeniami olbrzymów; w najgłębszym stawie zatopiona skrzynia (róg wystaje nad wodę, bąble). Przytrzymane E w środku (`ExpeditionInteraction._update_dig`, podpowiedź „[Hold E] Bog Iron 40%”, puszczone E: postęp opada): kożuch po 2 s daje 1-2 Bog Iron do plecaka i blednie, skrzynia po 3 s wypuszcza relikt (artefakt) na wodę. Nowy przedmiot **Bog Iron** (model `bog_iron.glb`, wpis w bazie danych). Test: `tests/test_marsh.tscn` (+11 sprawdzeń). Przy okazji: stabilniejsze sprawdzenia bruzdy przy arenie (średnia z obu stron) i spojrzenia bazyliszka (kierunek z czystym widokiem).
  - [x] Waders i Honey Tea (2026-11-26). Nowa znajdźka „plan” (`Pickup.plan_entry`, model `plan_scroll.glb`): E od razu uczy projektu. Projekt Waders leży na najwyższej hubie olbrzyma najbliższego lądowiska, tuż przed świecącą dziuplą (dziupla w modelu przeniesiona nad najwyższą hubę). Warsztat: **Waders** = 2 Toxin Gland + 3 Bog Iron (ulepszenie; podpowiedź „Plan: in a Mire Titan's hollow”), na bagnie płycizna bez spowolnienia i pijawki się nie przysysają. Kuchnia: **Honey Tea** = 2× Honey, przyssane pijawki odpadają same po 2 s (`LeechSwarm.self_detach`); miód da Honeybell (krok 6), do tego czasu danie jest w kuchni, ale nie ma z czego go ugotować. Ikony `toxin_gland`, `bog_iron`, `waders`, `honey_tea` (`tests/_make_icons.tscn`), fakty „craft” w bazie danych. Test: `tests/test_marsh.tscn` (+13 sprawdzeń), wszystkie testy gry zielone; zrzut `marsh_ingame_17_waders_plan.png`. Przy okazji: stabilniejsze testy mostów (koniec korzenia liczony w metrach) i brzegu areny (średnia z 8 kierunków). Przystań Sporekinów usunięta z planu (2026-11-25). Do zrobienia później: Waders widoczne na farmerze.
  - [x] Bonepicker, Honeybell i Bone Meal (2026-11-26). **Bonepicker** (`bonepicker.gd`, 300 życia) siedzi w gnieździe z kości na zboczu Kościanego Kurhanu (`BoneNest`, 9 m w bok od kręgosłupa szkieletu, obok żeber); budzi się, gdy farmer wejdzie na kurhan albo go trafi. Faza 1: krąży 11 m nad graczem; przed nurkowaniem pod graczem rośnie cień sępa (1,5 s: idzie za graczem, na ostatnie 0,65 s staje, sęp krzyczy i spada), trafienie = 12 obrażeń i kradzież 1 przedmiotu z plecaka (świecąca kula w szponach); trafiony z łupem upuszcza go (spada na ziemię), niedogoniony łup ląduje w gnieździe. Faza 2 (poniżej 50%): ląduje przy graczu, z bliska bije skrzydłami (10 + odrzut), z daleka rzuca kośćmi po łuku (14, `BoneThrow`); żebra i inne przeszkody zatrzymują kości. Snapper go nie trzyma, Boomshroom ogłusza na pół czasu. W walce reżyser czeka, HUD pokazuje pasek życia. Nagroda: nasiona **Honeybell** ×3, **Old Bones** ×4, projekt **Bone Meal** (raz); gniazdo oddaje skradzione rzeczy + 2-3 znajdźki. Cień to siatka dopasowana do terenu (promienie w dół) z nieoświetloną sylwetką: decal ginął w mgle bagna. **Honeybell**: nowa uprawa (`data/plants/honeybell.tres`, model `art/models/plants/honeybell.glb` w 3 etapach, bursztynowe dzwonki świecą nocą), plon Honey, więc Honey Tea da się już ugotować. **Bone Meal**: warsztat 2 Old Bones = 2 Bone Meal (z projektem); roślina rośnie dwa razy szybciej do zbioru (`Plant.bone_fed`, w zapisie, jasny pył na ziemi). Pasek w bazie: drugie naciśnięcie klawisza slotu przełącza wariant: slot 5 = nasiona spoza paska (Mistbloom, Moonpetal, Glade Bloom, Cluster Shroom, Honeybell; wcześniej Moonpetal i Glade Bloom nie dało się posadzić), slot 7 = nawóz albo Bone Meal. Modele `tools/blender/marsh_bonepicker.py` (sęp w locie z osobnymi skrzydłami, sęp na ziemi z piórami przylegającymi jak dachówki, gniazdo, Old Bones, worek Bone Meal, miód, Honeybell). Wpisy w bazie danych: Bonepicker, Old Bones, Honeybell, Bone Meal; ikony. Testy: `tests/test_marsh.tscn` (+27 sprawdzeń), `tests/test_farm_loop.tscn` (+18), wszystkie testy gry zielone. Zrzuty `marsh_ingame_18_bonepicker_nest.png`, `19_bonepicker_dive.png`, `19b_dive_shadow.png`, `20_bonepicker_ground.png`, `crop_honeybell_day.png`, `crop_honeybell_night.png`. Dźwięki zastępcze (`roar`, `dash`, `throw`).
  - [x] Bogmaw Elder, Rice Paddy, Marsh Map, wpisy w bazie danych, test etapu (2026-11-26). **Bogmaw Elder** (`bogmaw_elder.gd`, 650 życia, model `bogmaw.glb` z osobną żuchwą): śpi pod błotnym jeziorem areny (nad błotem oczy i grzbiet), budzi się, gdy gracz wejdzie na arenę. Faza 1: pływa pod błotem (bąble zdradzają), pod graczem w jeziorze albo na pasie brzegu (do 4 m) rośnie krąg bąbli (1 s), potem wyskok z ugryzieniem (22); w 35% chwyta i ciągnie do jeziora (8/s, 3 naciśnięcia dashu uwalniają, podpowiedź w HUD); między atakami wynurza same oczy (×2 obrażeń), co trzeci raz ryk z falą po arenie (14, trzeba przeskoczyć). Faza 2 (poniżej 50%): tarza się, arena i szeroki brzeg to grzęzawisko (gracz ×0,5), 5 kęp-wysepek (`MudIsland`: bez spowolnienia, tam nie wyskakuje, toną po 6 s stania i wynurzają się gdzie indziej), wyskok dokładnie pod graczem po 1,2 s wybrzuszenia błota; Snapper obok punktu wyskoku łapie go (ogłuszenie 3 s nad błotem, `TrapPlant.snap_boss`). Rzucone nasiona pływają na wodzie i błocie (`surface_y`). Nagroda: ryż ×4, **Bogmaw Tooth**, projekt **Rice Paddy** (raz), etap 2 bagna (`marsh_stage2`), latarnia ląduje na brzegu areny. **Rice Paddy**: warsztat 2 Bog Iron + 2 kryształy; budowla w bazie (`rice_paddy.gd`, model `rice_paddy.glb`: rama z ziemi, woda, ryż w 3 etapach), bez podlewania, dojrzewa po 2 cyklach, E = 2-3 ryżu, w zapisie; slot 10 przełącza Mushroom Log / Rice Paddy. Kuchnia: **Rice Bowl** (2 ryżu, +40 max zdrowia). **Marsh Map**: u handlarza Sporekinów po pokonaniu Puffkinga (3 Mycelium Fiber + 2 Glow Spores), odblokowuje „Mist Marsh” na ekranie wyprawy (w buildzie debug zawsze). Baza danych: Bogmaw Elder, Mire Titan, Waders, Rice, Bogmaw Tooth (fakty z walki, wspinaczki, warsztatu, kuchni). Testy: `tests/test_marsh.tscn` (+36: boss obie fazy, Marsh Map, kompletność etapu), `tests/test_farm_loop.tscn` (+14: Rice Paddy, Rice Bowl), wszystkie testy gry zielone. Zrzuty `marsh_ingame_21_bogmaw_eyes.png`, `22_bogmaw_leap.png`, `23_bogmaw_mire.png`, `crop_rice_paddy_day.png`. Dźwięki zastępcze (`roar`, `bite`, `boom`).
- [x] **Etap 1 Bagien Mgieł skończony** (kroki 1–7, 2026-11-26). Następnie: playtest autora; potem etap 2 bagna.
- [x] Nastrój Bagien Mgieł (2026-12-19, `scripts/fx/marsh_mood.gd`, szkice `marsh_mood_sheet_*.png`, w grze `marsh_style_A/B/C.png`): trzy style, każdy z własnym dniem i nocą: **A** kwaśny świt (limonka + magenta), **B** neonowa mgła (indygo + róż), **C** żar (śliwka + ogień). Ciemny pierwszy plan, świecąca dal, nieruchoma wielka tarcza nad kurhanem (`marsh_sky.gdshader`), woda jak lustro ze świecącą linią brzegu, świecące drobiny w mchu, martwe drzewa-sylwetki (`DetailGen` gnarl) i kępy trzcin przy brzegach, jasna krawędź farmera i stworzeń (`rim_overlay.gdshader`). Burza i mgła poziomu II nadal działają.
  - [x] style przypisane do etapów bagna (2026-12-26): `MarshMood.STAGE_STYLES` = zielony, niebieski, czerwony. Zwykła gra ma na razie tylko etap 1, więc dwa pozostałe pokażą się z etapami 2 i 3 (w wersji debug **F6** przełącza w locie),
  - [x] stary wygląd bagna usunięty (2026-12-26): kod, 24 modele i 70 zrzutów; lista w [docs/Bagno_nowy_styl_plan.md](docs/Bagno_nowy_styl_plan.md), sekcja 7.
  - [ ] farma w nowym stylu (kadr wzorcowy `art/source/look_frames/img/FA_M.jpg`): wesoła, pełne nasycenie, rządzi mięta. Wcześniejsze szkice flory 2026-12-19 (`tests/_farm_mood.tscn`, `tests/_farm_flora.gd`): `farm_mood_sheet_gallery.png` (gatunki: spokój i dotyk), `farm_mood_touch.mp4`. Dominuje mięta, flora w wielu kolorach, siedem gatunków reaguje na dotyk; pomysły na rośliny do wykorzystania, wygląd według kadru wzorcowego. Odrzucone: ziemska flora, wiatrak, girlandy, planeta z pierścieniem, duży księżyc, drzewo z kulkami. Przy wstawianiu: budżet flory ok. 2 ms GPU, staw i drzewa przypominające ziemskie do wymiany.
- [x] Poprawki wyglądu bagna (2026-11-26): **Waders widać na farmerze** (`Player.set_waders`: kombinezon i buty w kolorze i połysku gumy, gną się z modelem); **noc na bagnie** jaśniejsza i księżycowa (`DayNight`: chłodne światło otoczenia, słaby niebieskawy księżyc, podświetlona mgła; tylko na bagnie, łąka i las zostają czarne); **kora korzeni** olbrzymów liczona tym samym przepisem co pień (smugi mchu, porosty), mech na wierzchu stonowany; **linia brzegu** gładka (wyżej); **grzebień bazyliszka** plisowany, z wyciętym brzegiem, żyłkami i dłuższymi kolcami; **czapla** przy odlocie rozkłada skrzydła i nimi macha (węzły `WingL/WingR` w `shoebill.glb`); **lotki** Bonepickera i czapli zaokrąglone, w dwóch warstwach pokryw (`bird_wing_round` w `marsh_stage1_sketch.py`). Zrzuty `marsh_ingame_6_night.png`, `7_night_water.png`, `12_titan_night.png`, `2_water_day.png`, `10_titan_root_walk.png`, `14b_basilisk_frill.png`, `14c_shoebill_flight.png`. Testy: +3 sprawdzenia w `tests/test_marsh.tscn` (Waders na farmerze, skrzydła czapli), stabilniejszy test rzutu kością.
- [x] Muzyka i tła bagna: zamówione w [docs/Muzyka_zamowienia.md](docs/Muzyka_zamowienia.md) (tła, kroki w wodzie, muzyka bagna, Bonepicker, Bogmaw Elder, efekty).

---

## M7. Czwarty biom: Mroźne Szczyty (Krąg II)

Opis etapów: [docs/Biomy_etapy.md](docs/Biomy_etapy.md) (sekcja 4). Ten sam sposób pracy co na bagnie, ale cały biom proceduralnie (teren, rośliny, lód, skały z generatorów; ręcznie tylko robot, stworzenia i boss).

- [x] **Szkic etapu 1 „Pierwszy Śnieg”** (2026-11-29, zaakceptowany 2026-11-30: „Akceptuję, do gry”): [docs/Mrozne_Szczyty_szkic.md](docs/Mrozne_Szczyty_szkic.md), rendery `art/source/sketches/peaks_*.png` + GIF zamieci, skrypt `tools/blender/frost_peaks_sketch.py` (teren z mapy wysokości jak w grze). Mapa 400 × 400 m, szczyt ok. 176 m nad doliną, szlak serpentynami (327 m, 111 m w górę), czytanie gór (skała / śnieg / lód / para), Parujące Źródła (11 tarasów trawertynu), zamarznięty robot (ok. 36 m w siadzie, do pasa w lodzie), kocioł na szczycie w wiecznej śnieżycy z oczami kocurów, lodowiec ze szczelinami, Frostspire, Chimeglass, Heater Bloom, Frost Thistle, zorza nocą.
  - Decyzje autora (2026-11-29): mini-biom Parujące Źródła, punkt orientacyjny to zamarznięty robot (roboty mają grać kluczową rolę), nic nie prowadzi do bossa, na szczycie zawsze śnieżyca, boss to śnieżne kocury zamiast yeti (muzyka gotowa), małe obrażenia od upadku w górach, stworzenia po staremu, odblokowanie później (w debug wszystko otwarte).
- [x] **Szczyty testowe w grze** (2026-12-01): na ekranie wyprawy „Frost Peaks”, **tylko w buildzie debug** (`ExpeditionPrep.peaks_open()`), bez stworzeń i bossa (`scenes/levels/expedition_peaks.tscn`, `scripts/expedition/peaks_expedition.gd`). Zrzuty `art/source/sketches/peaks_ingame_1..8_*.png` (`tests/_peaks_shots.tscn`).
  - Wspólna klasa terenu `BiomeTerrain` (`scripts/world/biome_terrain.gd`): siatka, kolizja, ściany i zapytania wydzielone z lasu i bagna (las i bagno bez zmian w wyglądzie i zachowaniu).
  - Teren `PeaksTerrain` (`scripts/fx/peaks_terrain.gd`): szablon układu obrócony i odbity z ziarna (lądowisko, masyw z kotłem ok. 120-150 m nad doliną, wzgórze źródeł, półka robota z klifem, lodowiec ze szczelinami, strumień, 6 szczytów na brzegu), potem szum: granie (ridged), półki skalne płatami tylko na masywie, żleby promieniście. **Szlak**: serpentyny od lądowiska do krawędzi misy, nachylenie najwyżej 0,6, nigdy w dół, na końcu rampa do dna kotła. Maski w kolorze wierzchołków: śnieg (wysokość, nachylenie, zawietrzna, łaty w dolinie, stopiony przy Heater Bloomach), lód, żwir szlaku, ciepło źródeł. Ładowanie ok. 2,8 s.
  - Shader ziemi `peaks_floor.gdshader`: skała w warstwach rzutowana z trzech stron z porostem, tundra i piarg, żwir szlaku, śnieg z falami od wiatru i iskrami, gładki lód (szczeliny granatowe), mech i trawertyn przy basenach.
  - Detale z generatora `FrostGen` (`scripts/world/frost_gen.gd`, na helperach `DetailGen`, po 6 wariantów) i `PeaksProps` (shadery `peaks_prop.gdshader` ze śniegiem na wierzchu i świeceniem nocą, `peaks_ice.gdshader`): Frostspire ×3, Chimeglass ×2 z dzwoneczkami, Heater Bloom, Frost Thistle, szronowa trawa, mech, sople pod krawędziami półek, pióra szronu pod wiatr przy kotle, seraki, głazy ze śniegiem, piarg. Rozsiew `PeaksDetails` (MultiMesh w kawałkach, kolizja pni, dużych głazów i seraków, nic na szlaku).
  - `PeaksLandmarks`: zamarznięty robot z `art/models/peaks/robot.glb` (`tools/blender/peaks_robot.py`, ta sama bryła co w szkicu, 31 tys. trójkątów, kolizja uproszczona), nocą soczewki, rdzeń i miganie lampki; Parujące Źródła z basenami (`peaks_spring_water.gdshader`), ściankami tarasów i naciekami z trawertynu, parą (cząsteczki) i ciepłym światłem nocą.
  - `PeaksWeather`: śnieg wokół gracza, śnieżyca nad kotłem (FogVolume `peaks_blizzard.gdshader` + smugi wzdłuż wiatru, widać ok. 20-30 m), z daleka czapa chmury (`peaks_cloudcap.gdshader`); mgła wolumetryczna włączana tylko blisko szczytu, w śnieżycy góry tła ukryte.
  - `DayNight.frost`: rzadsza mgła, chłodna noc z księżycem, zorza w shaderze nieba (falista wstęga z jasnym dolnym brzegiem i promieniami).
  - Farmer: `Player.traction` (lód: wolniej rusza i hamuje), `Player.fall_damage` (w górach upadek z ponad 7 m boli: 3 Kondycji za metr), gruby śnieg spowalnia do 75% (szlak i skała nie).
  - Wydajność (`tests/_peaks_bench.tscn`, 1920 × 1080, GTX 1050): 10-14 ms GPU w dolinie, przy robocie i w kotle, źródła ok. 15 ms (para); 60 kl./s.
  - Testy: `tests/test_peaks.tscn` (teren, szlak, tarasy, robot, detale, łączność od lądowiska do kotła, źródeł i robota, śnieg, lód, upadek, noc) i `tests/test_peaks_seeds.tscn` (układ na 20 ziarnach; sprawdzone 40/40).
  - [ ] Dalej: ślady stóp zasypywane przez śnieg, oddech farmera, śnieżne czapy na górach tła, jaskinie lodowe.
- [x] **Etap 1 w grze** (2026-12-10, wszystkie 6 kroków, test `peaks`): wychłodzenie (pasek Warmth, szron na ekranie, Heater Bloomy, źródła, ciepłe szczeliny w kotle), dzikie krzaki i Thermal Pepper (jedzenie z 3. slotu, rzut PPM: żar), reżyser „śnieg pęka” (Shardskipper, Gale Piper, Driftroller), Cagefrondy, żyły Frost Core w szczelinach z lodowymi pochylniami, wejście na robota z projektem Insulated Suit, Steamtusk (szarże, gejzery) i Puffmites, uprawy Heater Bloom i Thermal Pepper (rośnie tylko obok Heater Blooma), Ember Stew, boss Rimecat Pride z Hoarfrost (wycie, dęba, lodowy pancerz), nagrody (Ice Pick, Rimecat Pelt), etap 2 odblokowany. Do zrobienia później: trofeum ze Steamtuska (kawałek trawertynu z planu, jeszcze nie ma), plan odblokowania Szczytów (autor), fabuła robota (autor).
- [x] **Plan rozgrywki etapu 1** (2026-12-10, zaakceptowany; stwory z dodanymi szczegółami, Steamtusk v2 bez kominów): [docs/Mrozne_Szczyty_etap1.md](docs/Mrozne_Szczyty_etap1.md), szkice `art/source/sketches/peaks_stage1_*.png` + GIF-y ruchu (`tools/blender/peaks_stage1_sketch.py`, stwory wg zasad wyglądu v2), makieta paska ciepła z gry `peaks_ingame_9_cold_mock.png`. Wychłodzenie (pasek Warmth; grzeją Heater Bloomy, źródła, ciepłe szczeliny w kotle, Thermal Pepper), reżyser „śnieg pęka”, Shardskipper (koziołkujący kryształowy czworościan, odrzut), Gale Piper (pęk rur, mroźny podmuch odpycha), Driftroller (stwór-balon w śnieżnej kuli, elita), Cagefrond (klatka z kryształowych liści), Puffmite; szczeliny z żyłami Frost Core, wejście na robota (projekt Insulated Suit na dłoni), Steamtusk (mini-boss źródeł), Rimecat Pride z matką Hoarfrost (boss, 3 fazy); nagrody: Thermal Pepper i Heater Bloom do bazy, Ember Stew, Insulated Suit, Ice Pick, Rimecat Pelt.
- [x] **Etap 2 w grze** (2026-12-12, wszystkie 6 kroków, test `peaks2`): poziom na biom na ekranie wyprawy (Szczyty II po pokonaniu Hoarfrost, w buildzie debug zawsze), `PeaksStage2` buduje etap na tej samej mapie: zamiecie (`Whiteout`, mgła w DayNight, smugi i biel na ekranie, łuny ciepła przez biel), lawiny od hałasu (`AvalancheSlope`: strzały, wybuchy, podmuchy, nawis do trafienia, fala, zasypanie, skały-osłony, zwały), cienki lód z rampą (`ThinIce`), lodospady (`IceFall`, wspinaczka `Player.climb`), Frostskater i Echoveil, Dolina (`CrystalHollow`: kryształowa ziemia w terenie i shaderze, drzewa Songglass, krąg golemów, ciepło) z Prism Wardenem, lodowa hala nad kotłem (`IceHall`) z Avalanche Matron i młodymi, nagrody (projekt Resonance Harp, Snowglass Lily, Songglass Shard, Matron Crest, etap 3), Harfa w bazie (obrońca w najeździe), Snowglass Lily (warunek „z dala od”), Clearsight Tea, 14 wpisów w bazie danych, ikony. Modele: `tools/blender/peaks_models2.py`; zrzuty `peaks_ingame_20..26_*.png` (`tests/_peaks2_shots.tscn`). Różnice wobec planu: hala stoi nad kotłem na szczycie (wylot od strony szlaku), Echoveil powtarza dźwięki kroków, strzału i dzwonka kryształu. Do zrobienia później: dźwięki etapu 2 (autor), plan etapu 3 „Noc Polarna”.
- [x] **Plan rozgrywki etapu 2 „Zamieć i Lawina”** (2026-12-12, zaakceptowany): [docs/Mrozne_Szczyty_etap2.md](docs/Mrozne_Szczyty_etap2.md), szkice `art/source/sketches/peaks_stage2_*.png` (`tools/blender/peaks_stage2_sketch.py`). Zamiecie (zapowiedź 5 s, widać 15 m, wychłodzenie ×2), lawiny od hałasu (napięcie śniegu, nawis, zasypanie, osłona za skałą, zwały do końca wyprawy), cienki lód nad szczelinami, lodospady z Ice Pickiem; Frostskater (trójnóg-ślizgacz z żaglem), Echoveil (trójskrzydły wirnik z zamieci, powtarza dźwięki i owija); Dolina Kryształowych Golemów z drzewami Songglass i Prism Wardenem (kule się odbijają, wrażliwy, gdy dźwięczy); boss Avalanche Matron w lodowej hali (głazy, ryk i lawina przez wylot, szał z młodymi i sople); nagrody: Resonance Harp (obrońca w najeździe), Snowglass Lily (rośnie z dala od Heater Blooma), Clearsight Tea, Songglass Shard, Matron Crest.
- [x] **Plan rozgrywki etapu 3 „Noc Polarna”** (2026-12-18, zaakceptowany 2026-12-19): [docs/Mrozne_Szczyty_etap3.md](docs/Mrozne_Szczyty_etap3.md), szkice `art/source/sketches/peaks_stage3_*.png` (`tools/blender/peaks_stage3_sketch.py`). Decyzja autora: bez wiecznej nocy i zamarzającej broni, zostaje trzeszczący lodowiec i tunele. Trzeszczący lodowiec (linie przesunięć, nowe szczeliny, przewracające się seraki), tunele pod lodowcem (wnęki, Hjaltar przechodzi pod lodem), Thawborer i Rimeweaver, Arka w Lodowcu z The Mimic Crew (skorupy-koloniści, skaner, echo strzału), Hjaltar (4 fazy: spod lodu, lodowe groby, lot, kry), Cryo Rifle (slot na pasku), Ark Alloy, Ark Log (tekst autora), Cryo Pylon. 7 pytań do autora.
- [x] **Etap 3 w grze** (2026-12-19, wszystkie 6 kroków, test `peaks3`): poziom III na ekranie wyprawy (po Avalanche Matron, w buildzie debug zawsze), trzeszczący lodowiec z nowymi szczelinami i serakami, tunele z Thawborerami i przejściami Hjaltara, Rimeweaver, Arka z The Mimic Crew, Cryo Rifle, Hjaltar (4 fazy), Cryo Pylon. Różnice względem planu: początek [docs/Mrozne_Szczyty_etap3.md](docs/Mrozne_Szczyty_etap3.md).
- [ ] Etap 3, od autora: teksty 4 stron Ark Log, rola kapsuł w Arce, co odblokowuje pokonanie Hjaltara.

---

## M8. Piąty biom: Jaskinie Lawowe (Krąg III)

Plan: [docs/Jaskinie_Lawowe_plan.md](docs/Jaskinie_Lawowe_plan.md) (zaakceptowany 2026-12-19). Ten sam sposób pracy co w Szczytach.

- [x] Akceptacja planu (2026-12-19).
- [ ] Szkic nastroju etapu 1 „Gardło Wulkanu” (2026-12-20, stary wygląd, do dopasowania do nowego stylu, czeka na ocenę: [docs/Jaskinie_Lawowe_szkic.md](docs/Jaskinie_Lawowe_szkic.md)).
- [ ] Próba techniczna: podłoga i sufit z ziarna, kamera w korytarzu, pomiar klatek.
- [ ] Mapa testowa w grze (tylko debug, bez stworzeń).
- [ ] Szkice stworzeń i plan rozgrywki etapu 1.
- [ ] Etap 1 w grze (6 kroków).

---

## M9. Szósty biom: Kryształowe Kaniony (Krąg III)

Plan: [docs/Krysztalowe_Kaniony_plan.md](docs/Krysztalowe_Kaniony_plan.md) (zaakceptowany 2026-12-19; stan pracy i komendy na początku dokumentu). Ten sam sposób pracy co w Szczytach. Do gry wchodzi jako trzeci z nowych biomów, po Pustyni i Rozlewiskach.

- [x] Akceptacja planu (2026-12-19, z propozycjami przy pytaniach).
- [ ] Szkic nastroju etapu 1 „Rezonans”: [docs/Krysztalowe_Kaniony_szkic.md](docs/Krysztalowe_Kaniony_szkic.md) (gotowy 2026-12-20, stary wygląd, do dopasowania do nowego stylu).
- [ ] Próba zasady na szarych bryłach: strzał w kryształ, łańcuch fal, kładka.
- [ ] Mapa testowa w grze (tylko debug, bez stworzeń).
- [ ] Szkice stworzeń i plan rozgrywki etapu 1.
- [ ] Etap 1 w grze (6 kroków).

---

## M10. Lewitujące Wyspy (Krąg III)

Plan: [docs/Lewitujace_Wyspy_plan.md](docs/Lewitujace_Wyspy_plan.md) (2026-12-19, zaakceptowany). Ten sam sposób pracy co w Szczytach.

- [x] Akceptacja planu (2026-12-19).
- [ ] Szkic nastroju etapu 1 „Niebo pod Stopami” (gotowy 2026-12-20, stary wygląd, do dopasowania do nowego stylu, czeka na ocenę autora: `art/source/sketches/isles_*`).
- [ ] Próba techniczna: lekka grawitacja, odstępy między wyspami, upadek i powrót, pomiar klatek.
- [ ] Mapa testowa w grze (tylko debug, bez stworzeń).
- [ ] Szkice stworzeń i plan rozgrywki etapu 1.
- [ ] Etap 1 w grze (6 kroków).

---

## M11. Kolejny biom: Pływowe Rozlewiska (Krąg II)

Plan: [docs/Plywowe_Rozlewiska_plan.md](docs/Plywowe_Rozlewiska_plan.md) (2026-12-19, zaakceptowany). Ten sam sposób pracy co na Bagnach i w Szczytach.

- [x] Akceptacja planu (2026-12-19, odpowiedzi na pytania: jak w propozycjach).
- [ ] Szkic nastroju etapu 1 „Między Przypływami” (odpływ i wysoka woda): stary wygląd, do dopasowania do nowego stylu, [docs/Plywowe_Rozlewiska_szkic.md](docs/Plywowe_Rozlewiska_szkic.md), rendery `art/source/sketches/tidal_*`.
- [ ] Próba techniczna: ruchoma woda, pływanie, pomiar klatek.
- [ ] Mapa testowa w grze (tylko debug, bez stworzeń).
- [ ] Szkice stworzeń i plan rozgrywki etapu 1.
- [ ] Etap 1 w grze (6 kroków).

---

## M12. Szklana Pustynia (Krąg II)

Plan: [docs/Szklana_Pustynia_plan.md](docs/Szklana_Pustynia_plan.md) (zaakceptowany 2026-12-19; stan prac na początku dokumentu). Ten sam sposób pracy co w Szczytach.

- [x] Akceptacja planu (2026-12-19, według propozycji; pytanie o roboty otwarte).
- [ ] Szkic nastroju etapu 1 „Morze Szklanych Wydm”: gotowy 2026-12-20, stary wygląd, do dopasowania do nowego stylu, czeka na ocenę ([docs/Szklana_Pustynia_szkic.md](docs/Szklana_Pustynia_szkic.md), `art/source/sketches/desert_*`).
- [ ] Próba techniczna: cień z promienia, pasek upału, zjazd po szkle, pomiar klatek.
- [ ] Mapa testowa w grze (tylko debug, bez stworzeń).
- [ ] Szkice stworzeń i plan rozgrywki etapu 1.
- [ ] Etap 1 w grze (6 kroków).

---

## 🧍 Postacie i stworzenia (plan: [docs/Postacie_plan.md](docs/Postacie_plan.md), wersja 2 z 2026-11-29)

Stwory mają być kosmiczne, nie ziemskie; farmer to postać wzorcowa (sylwetka i ruch). Najpierw szkice i jedna postać do końca, dopiero potem generator. Wygląd: [docs/Styl_graficzny.md](docs/Styl_graficzny.md).

- [x] Etap 0: przegląd (2026-11-29): arkusze `art/source/sketches/chars_0_lineup_*`, `chars_1_silhouette_*`, `chars_2_*` (`tests/_char_shots.tscn`), spis postaci, pomiar `tests/_char_bench.tscn` (100 stworów ze szkieletem: +1 ms GPU, +2,3 ms CPU; liczą się materiały, nie trójkąty).
  - Zasady wyglądu v1 nieprzyjęte. Poprawki autora: stwory za bardzo ziemskie (mają być kosmiczne), sylwetka i ruch farmera wyglądają sztucznie. Plan przerobiony na wersję 2.
- [x] Etap 1: kosmiczny język stworów (szkice): 5–6 obecnych ról w obcej wersji, 3–4 nowe plany ciała, GIF-y ruchu, test sylwetki, zasady wyglądu v2. Kierunek przyjęty 2026-11-30; zasady wyglądu v2 w planie.
  - [x] Szkice (2026-11-29, `tools/blender/alien_sketch.py`): 6 ról na 6 planach ciała (Muncher = tocznik, Puffer Frog = skoczek, Razorwing = wirnik, Thornback = promienisty, Bog Basilisk = ślizgacz z koroną oczu, Stilt Shoebill = trójnóg z wabikiem), line-up w dzień i w nocy, sylwetki „dziś / propozycja”, GIF-y ruchu (`art/source/sketches/alien_*`).
  - [x] Ocena autora (2026-11-30): kierunek przyjęty. Otwarte do etapu 5: pierwszy plan ciała (tocznik odrzucony 2026-12-22), nazwy.
  - [ ] **Muncher „Śpioch”**: szkic przyjęty 2026-12-22 (`art/source/sketches/muncher_sleeper_3_day.jpg`). Model do gry w kolejce łąki; autor chce mu wtedy dodać więcej szczegółów i detali. `muncher.glb` używa też Rotling w lesie (`rotling.gd`), więc nowy model dostaje nową nazwę pliku.
  - [ ] **Pollenbug, Lumimoth i Drifter**: szkice przyjęte 2026-12-23, opis w [docs/Postacie_plan.md](docs/Postacie_plan.md). Modele do gry w kolejce łąki.
- [x] Etap 2: farmer: nagranie obecnego ruchu w grze, lista, co wygląda sztucznie i dlaczego, 2–3 warianty sylwetki; decyzja o doświetleniu nocą. Zamknięty 2026-12-06: proporcje A (krępy), hełm D w grze.
  - [x] Nagranie i diagnoza (2026-11-30): 11 ujęć `art/source/sketches/farmer_motion_*.gif` (`tests/_farmer_motion.tscn`, stały czas gry, pomiar ślizgania stóp), 10 przyczyn sztuczności i lista poprawek ruchu w planie.
  - [x] Lista poprawek ruchu: bez uwag autora.
  - [x] Hełm (poprawka autora 2026-11-30: nieprzezroczysty, mniejszy, kapelusz zostaje): szkic 3 wariantów gotowy (`art/source/sketches/helmet2_*.png`, `tools/blender/helmet_sketch.py`); wybór wariantu, potem wdrożenie do `player.glb`.
    - Runda 2: A, B, C odrzucone; „bańka, ale nieprzezroczysta” (inspiracja Commando z RoR2). Szkic D, E, F (`helmet3_*.png`): kula R 0,22 m z dużym wizjerem.
    - [x] Wdrożony wariant D (2026-12-01): biała bańka z bursztynowym wizjerem (nocą świeci), kapelusz 5 cm niżej; `tools/blender/player_helmet.py` → `player.glb`, kopia `art/source/player_before_bubble.blend`.
  - [x] Test przenoszenia animacji Quaternius UAL (pobrana darmowa wersja, `art/third_party/quaternius_ual1/`, spis w `art/third_party/LICENSES.md`) na szkielet farmera (2026-12-05): retargeting Godota przy imporcie (`SkeletonProfileHumanoid`, `tests/retarget/`), działa w 10 ruchach; do poprawy osie dłoni i brak `UpperChest`. Wyniki w planie, GIF-y `art/source/sketches/retarget_*.gif`.
  - [x] 2–3 warianty sylwetki farmera (szkic) i decyzja o doświetleniu nocą.
    - [x] Szkic (2026-12-06): studium proporcji A krępy / B smukły / C uroczy (`art/source/sketches/farmer_sil_*.png`, `tools/blender/farmer_silhouette_sketch.py`). Doświetlenie nocą w dużej mierze załatwia świecący wizjer.
    - [x] Wybór autora: A (krępy); liczby w `VARIANTS` szkicu, cel dla nowego modelu (etap 4).
- [x] Etap 3: kontrakt postaci, szkielet dwunożny, wspólny komponent postaci w Godocie, walidator.
  - [x] 3a: kontrakt (`docs/Postacie_kontrakt.md`), komponent `CharacterVisual`, farmer przez komponent bez zmiany wyglądu, walidator `tests/test_characters.gd` (2026-12-06).
  - [x] 3b: budowniczy szkieletu z osiami z profilu (`tools/blender/chars/skeleton.py`), sprawdzenie kontraktu w Blenderze, manekin w proporcjach A (`mannequin_a.glb`) na animacjach UAL, stopy na terenie, patrzenie, sprężyste kości, test `character_motion`, pokaz na bagnie (2026-12-06).
- [ ] Etap 4: farmer jako postać wzorcowa: model, szkielet, animacje warstwami (klipy, start/hamowanie/skręt, pochylenie, IK stóp, sprężysty plecak i kapelusz), obok starego, testy gry zielone.
  - [x] 4a: szkic nowego farmera na szkielecie z kontraktu, trzy warianty detalu (A v1 dopracowany, B polowy, C pionier), 6 materiałów zamiast 20; wybrany B „polowy” (2026-12-10).
  - [x] 4b: model wybranego wariantu w docelowej jakości (gęsty detal, kości sprężyste, gniazda), kontrakt bez wyjątków (2026-12-10, `farmer_b.glb`, 37,9 tys. trójkątów, 6 materiałów, 67 kości).
  - [ ] 4c: animacje warstwami, nowy farmer w grze obok starego (przełącznik). Zrobione 2026-12-10, czeka na ocenę autora: farmer v2 w grze, F7 = farmer v1; klipy UAL z dopasowaniem kroku i synchronizacją faz, pochylenie, oddech, przysiad, kroki w miejscu, patrzenie, woderki z części w UV2, poprawka pachy (docs/Postacie_plan.md, 4c). Decyzja 2026-12-11: własne klipy. Od 2026-12-12 w grze (bieg w ośmiu kierunkach przy celowaniu, chód, start, stop), czeka na ocenę autora w grze. Znane: zawrócenie z pełnej prędkości ślizga bardziej niż z UAL (pomysł: klip skrętu z poślizgiem, do szkicu), pięta na zboczu wchodzi w teren przy lądowaniu. Poprawione 2026-12-11: strzał na farmerze v2 (nie grał) i pomiar ślizgania stóp (tabela z 2026-12-10 była błędna).
  - [ ] 4d: nagranie porównawcze, akceptacja, usunięcie starego modelu i wyjątku.
- [ ] Etap 5: pierwszy obcy typ ciała do końca, zastępuje 1–2 obecne stwory o tej samej roli.
- [ ] Etap 6: generator pierwszego typu (części, proporcje, palety z ziarna, pula wariantów).
- [ ] Etap 7: drugi obcy typ ciała, wydzielenie wspólnego kodu.
- [ ] Etap 8: wymiana reszty stworów po jednym, ludki i NPC na szkielecie farmera, bossowie ręcznie na kontrakcie.

---

## 🔜 Dalej (po M5, wybierać z puli wg playtestów)

- [ ] **Światło farmera jako postęp** (pomysł autora, 2026-12-22): w nowej, ciemnej nocy farmer zaczyna bez światła, a w późniejszych etapach zdobywa latarkę, świecącego drona i noktowizję. Do ustalenia: co z dzisiejszą latarką na hełmie i ulepszeniem Bright Lamp.
- [ ] Geny jako kafelki cech + laboratorium krzyżowania (`R1`)
- [ ] Kolejne rośliny-narzędzia (Floatroot jako platforma itd.) + **Seed Cannon**: wyrzutnia strzelająca nasionami z farmy (`E1`)
- [ ] Zagrożenia flory dla bazy: inwazyjne pnącza, chwasty z uciekłej mutacji (`R8`), rośliny-pasożyty + obrona (pielenie, roślina-konkurent, herbicyd)
- [ ] Pamięć gatunków (`K3`)
- [ ] Towarzysz z plecaka (`K7`)
- [ ] Ekosystem jako obrona farmy: drapieżnik-sojusznik przyciągnięty kwiatami (`K6`)
- [ ] Kurierzy próbek (`N3`) · Kolumny anomalii (`N7`)
- [ ] Zarośnięty plecak po porażce (`N6`)
- [ ] Farma, która gra (`R6`) · Wędrowiec (`R4`) · Glowroot (`R5`)
- [ ] Ucieczka mutanta (`R8`)
- [ ] Dreamfruit (`T5`) · Fotograf-przyrodnik (`E3`)
- [ ] Muzyka: spokojna w bazie, niepokojąca na wyprawie (baza wiedzy, sekcja 16)
- [ ] Dolina nocą przy wysokiej Równowadze: "grające" rośliny (`W2`). Sam cykl dnia i nocy oraz bioluminescencja przeszły do planu grafiki (wyżej).
- [ ] **Śpiewające rośliny** (pomysł użytkownika, 2026-11-12):
  - **Humming Corn:** kukurydza, która nuci, gdy wieje wiatr albo gdy podejdziesz.
  - **Chór drzew:** drzewa śpiewające razem pieśni w klimacie pieśni rdzennych Amerykanów.
  - Rośliny mogą zgrywać się w melodię, kiedy rosną obok siebie (łączy się z `W2` i `R6` "Farma, która gra").
- [x] **Horyzont i większa mapa** (uwaga autora, 2026-11-13; zrobione 2026-11-14): krawędzi świata już nie widać.
    - `TerrainRing` (`scripts/fx/terrain_ring.gd`): płaski środek (y = 0, cała rozgrywka), wokół wzgórza do grzbietu i dalsze pagórki do 260 m, które giną we mgle. Kolizję mają tylko zbocza przy granicy; płaski środek ma dalej własną podłogę `Ground` (grządki).
    - Łąka: obszar gry z ±45 m do ±64 m, grzbiet 92 m. Więcej znajdziek (15 dziennych, 7 nocnych, 26 miejsc), 6 krzewów, 5 miejsc na artefakt, więcej skał, drzew i trawy.
    - Baza: ściany z ±40 m na ±46 m, grzbiet 70 m.
    - Na zboczach rosną generowane drzewa (`TreeScatter` z `terrain` i `ring_inner`), kryształowe góry odsunięte na wzgórza i powiększone.
- [x] **Mapy 20x większe** (2026-11-20, po playteście: "za mało rzeczy do zobaczenia"): powierzchnia ok. 20x, bok ok. 4,5x.
    - Baza: ściany ±205 m (było ±46), płaski środek 192 m, grzbiet 250 m. Rdzeń farmy (grządki, chatka, brama, staw, warsztat, kapsuła) bez zmian, więc zapisy działają. 6 nowych stawów (woda do konewki), góry odsunięte na ok. 300 m i powiększone, 8 nowych.
    - Łąka: ściany ±285 m (było ±64), płaski środek 272 m. Dawny układ rozciągnięty 2x (lądowisko na z=68, legowisko Thornbacka na z=-62, źródło z poziomu 2 na (-54, 0)); 120 miejsc na znajdźki (60 dziennych + 28 nocnych na wyprawę), 26 dzikich krzewów, 16 miejsc na artefakt, 41 dodatkowych stadek stworzeń po całej łące (`WILD_HERDS` w `expedition.gd`). Przebudzenie rośnie wolniej (0,25/s zamiast 0,35), do strojenia w playteście.
    - Treść: gaje i polany z szumu (`clustering` w `TreeScatter`), nowy `PropScatter` (skały, grzyby-drzewa, latarniowce, stożki w grupach), więcej trawy, mchu i świetlików.
    - Wydajność (60 kl./s jak przed powiększeniem): drzewa w 3 poziomach szczegółów z tego samego ziarna (`TreeGenerator` lod 0/1/2, pełne do 25 m, średnie do 55 m, najlżejsze do 120 m; dalej mgła), bez płynnego przenikania (dithering kosztował ok. 5 ms), ograniczona liczba wariantów drzew (`variants`), trawa w kawałkach 32 m rysowanych do 75 m, świetliki i zarodniki wokół gracza (`particles_around_player`), cienie słońca do 70 m, teren z indeksami i jednym kwadratem w płaskim środku, `ScatterGrid` do sprawdzania odstępów. Ładowanie 5-8 s (przy pierwszym uruchomieniu ok. 14 s, bo generuje drzewa do pamięci podręcznej).
    - [x] **Droga do lądowiska na dużej łące** (2026-11-20, wariant B ze szkicu `art/source/sketches/beacon_B_*.png`): słup światła nad latarnią (`scripts/fx/evac_beam.gd`, widać ponad drzewami i przez mgłę, w dzień ciemniejszy turkus) + znacznik na HUD (`scripts/ui/beacon_marker.gd`): romb nad latarnią z odległością, poza ekranem strzałka przy krawędzi (za plecami z boku, omija paski i pasek narzędzi), bliżej niż 12 m znika.
- [x] **Maszyny farmy** (pomysł autora, 2026-11-13; szkic zaakceptowany i prototyp zrobiony 2026-11-15):
  - Szkic: `art/source/sketches/machines_1..6_*.png` (źródło `art/source/machines.blend`). Modele do gry buduje `tools/blender/machines_models.py` → `art/models/machines/*.glb` + ikona `art/ui/icons/drone_dock.png`.
  - **Dron nawadniający** (`scripts/farm/watering_drone.gd`, dok `drone_dock.gd`): warsztat „Watering Drone” (3 kryształy) daje dok; slot 9 na pasku stawia go na polu siatki, E zabiera. Dron podlewa spragnione rośliny w promieniu 14 m od doku (zbiornik 6 podlań, nie rusza konewki), z pustym leci do stawu, bez pracy wraca na dok. Nasiona-zagadki (Misty Water) zostawia graczowi. Dok w zapisie jako budowla `drone_dock`.
  - **Traktor** (`scripts/farm/tractor.gd`): stoi w bazie od startu, przy grządkach. E wsiada (farmer siedzi w fotelu, poza w `PlayerAnimator.set_seated`), WASD jedzie, E wysiada. LMB opuszcza siewnik: pasem 3 pól za traktorem zbiera dojrzałe uprawy i sadzi nasiona z wybranego slotu (inny slot = tylko zbiera). Pozycja w zapisie (`GameState.machines`).
  - Muzyka: po wejściu zawsze od początku `audio/music/cotton_eye_joe.mp3` (tylko lokalnie, w `.gitignore`, utwór chroniony); bez pliku gra własny „Hoedown Circuit”. Po wyjściu wraca „Homestead”.
  - Do zrobienia później: traktor z warsztatu zamiast od startu? orka (bruzdy na ziemi), dźwięk silnika, więcej dronów / ulepszenia zasięgu i zbiornika.
- [x] Czwarty biom: Mroźne Szczyty (2026-11-29, przeniesione do M7)

## 🌌 Kiedyś

- [ ] Finał (wstępny): Serce planety jako osobna scena + drzewa-kotwice z 3 biomów (`T3`). Potwierdzić po trzecim biomie.
- [ ] Pojazdy: Mini Rover, potem traktor i harvester
- [ ] Automatyzacja: rury, taśmy, autopilot pojazdów
- [ ] Drony zwiadowcze
- [ ] Wieżyczki z bazy wiedzy (13.3), jeśli obrona roślinami okaże się za mała
- [ ] Hydroponika, aeroponika, aquaponika
- [ ] Chimery (`R7`) · Migracja Skywhale (`K8`) · Skywhale jako archiwa (`T6`)
- [ ] Pozostałe biomy (jaskinie lawowe, las gigantów, wysoka trawa)
- [ ] Wydanie na itch.io

---

## ❓ Decyzje do podjęcia

Propozycje rozstrzygnięć są w [Design_Zywa_Planeta.md](Design_Zywa_Planeta.md). Poniżej to, co zostało otwarte:

- [ ] **#5** Ile planety jest dostępne bezpośrednio, a ile przez osobne sceny wypraw? (Propozycja na start: dolina z bazą = jedna scena, każdy biom = osobna scena wyprawy.)
- [x] **#8** Rozstrzygnięte 2026-11-12: pistolet zadaje obrażenia, stworzenia mają zdrowie i mogą zginąć (zastąpił ogłuszacz). Rośliny-narzędzia dalej łapią i ogłuszają.
- [ ] Czy zabijanie ma być wejściem "−" Równowagi biomu? Rozstrzygnąć w M4 (na razie zabicie drapieżnika daje +8 Przebudzenia).
- [x] Jak liczyć zasięg obrony w najeździe automatycznym? Rozstrzygnięte w M3: promień wokół każdego obrońcy + pojemność na najazd.
- [ ] **#9** Pojazdy bojowe: system czy opcja? (Propozycja: opcja, "Kiedyś".)
- [ ] **#10** Granice swobodnego budowania? (Propozycja: swobodne sadzenie, budynki na prostej siatce w bazie.)
- [ ] **#11** Woda i energia w różnych biomach? (Do zaprojektowania przy M5.)
- [ ] Czy oprócz liczb w dzienniku pokazywać stały pasek Równowagi na HUD? Rozstrzygnąć w playteście M4.
- [x] Czy baza też może być zagrożona (najazdy szkodników)? Tak, od wersji 2 (najazdy fauny w M3).
- [ ] **Czy Thornback wypada z gry?** Autor 2026-12-23: „olewamy, wypadnie prawdopodobnie z gry”. Do ostatecznej decyzji nie robić mu nowego wyglądu i nie usuwać kodu. Zależą od niego: Pistol Mk2 (koszt 2 × Thornback Spike w `recipes.gd`), nora na łące, Rot Thornback w lesie (ten sam `thornback.glb`), wpis w Codexie, zapis gry i 5 testów. Trzeba też ustalić, kto zamiast niego jest drapieżnikiem łąki.
- [ ] Ostateczna nazwa planety (robocza: Elysium-7) i gry.

## ⚠️ Pilnować

- [ ] Każdy nowy pomysł: czy wzmacnia ≥2 z 3 filarów? Czy da się go przetestować w małym prototypie?
- [ ] **Wygląd tylko według [docs/Styl_graficzny.md](docs/Styl_graficzny.md).** Decyzja jest finalna, nie proponujemy nowych stylów.
- [ ] **Najpierw szkic, potem wdrożenie.** Przed dodaniem czegoś nowego, co widać w grze (roślina, stworzenie, budynek, biom, efekt, UI), robimy szkic do akceptacji: rysunek 2D albo szybką bryłę w Blenderze z renderem. Dopiero po akceptacji model, animacje i kod. Przykłady w [Pomysly_rozszerzen.md](Pomysly_rozszerzen.md), sekcja "Do naszkicowania".
- [ ] Gracz zawsze widzi, **dlaczego** coś się dzieje (roślina nie rośnie, stworzenie przyszło, biom się zmienił).
- [ ] Wyższy poziom biomu = nowa zawartość, a nie tylko mocniejsi wrogowie.
- [ ] Żadnego czekania w czasie rzeczywistym.
- [ ] Każde zagrożenie bazy ma przyczynę, którą gracz rozumie, i jasną stronę (nawóz, minerały, mutacja). Najazd nigdy nie niszczy całej bazy.
- [ ] Obrona bazy nie może zamienić gry w tower defense: najazdy na żywo rzadko, większość rozstrzygana automatycznie.
- [ ] Zakres: jeśli etap trwa 2x dłużej niż planowano, wyciąć połowę jego listy.
