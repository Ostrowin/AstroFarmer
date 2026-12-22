# Zamówienia muzyczne i dźwiękowe

Lista dla czatu od muzyki: czego gra potrzebuje, gdzie to zagra i w jakim nastroju. Czat od gry dopisuje tu pozycje, kiedy jakaś funkcja potrzebuje muzyki albo sampla; czat od muzyki je realizuje (instrukcja: `docs/Muzyka_generowanie.md`), oznacza `[x]` i wpisuje, gdzie leży plik.

Format pozycji: **nazwa** (dla jakiej funkcji gry), nastrój i styl, długość / pętla, gdzie gra, jak ma być podpięte. Gotowy plik: `audio/music/<nazwa>.ogg` (muzyka) albo `audio/sfx/<zdarzenie>/<a|b|c>/` (efekty, patrz `tools/audio/build_sounds.py`).

> **Efekty dźwiękowe** od 2026-12-22 zbieramy w [Dzwieki_do_dodania.md](Dzwieki_do_dodania.md), nowych nie dopisuj tutaj. Tu zostaje muzyka.

## Do zrobienia

- [ ] **Muzyka traktora** (maszyny farmy, w grze od 2026-11-15): lokalnie gra oryginalny „Cotton Eye Joe” (plik w `.gitignore`, nie do publikacji), a bez niego „Hoedown Circuit”. Przed wydaniem gry potrzebna **własna melodia** w tym klimacie (skrzypce, banjo, tupiący rytm, pętla 60–90 s) albo licencja. Podpięcie: `Tractor.MUSIC_FALLBACK` w `scripts/farm/tractor.gd`.
- [ ] **Silnik traktora** (maszyny farmy): pętla pracy silnika (3D, w świecie), głośniejsza i wyższa przy gazie, plus krótki dźwięk odpalenia przy wsiadaniu. Efekty. Dziś przy wsiadaniu gra zastępczo `craft`.
- [ ] **Muzyka wyprawy** (łąka): „niepokojąca na wyprawie” z bazy wiedzy (sekcja 16). Cicha, napięta, dużo powietrza, nie zagłusza dźwięków natury i stworzeń. Pętla 2–3 min. Najlepiej dwie warstwy, które gra przełącza: spokojna (Przebudzenie < 50) i napięta (≥ 50, drapieżnik patroluje). Dziś na wyprawie muzyka milknie.
- [ ] **Muzyka rajdu / najazdu na bazę** (M3 i M4: najazd przy powrocie, 60–90 s obrony): krótka, rytmiczna, z wyraźnym końcem. Kandydat do sprawdzenia: „Heavy Pulse” (60 BPM, sam rytm), może w skróconej wersji.
- [ ] **Ostrzeżenie Przebudzenia 25** (M4: „ostrzeżenie dźwiękowe + kolor nieba”): krótki, niepokojący sygnał (1–2 s), np. niski róg albo dziwny akord. Efekt, nie muzyka.
- [ ] **Warstwa wiatru do tła** (dzień i noc, baza i łąka): brakuje dobrego nagrania CC0. Pętla 20–40 s bez szwu, delikatny wiatr w trawie. Gra pod `amb_*` w `Sfx` (pętle dnia i nocy).
- [ ] **Śpiewające rośliny** (pomysł autora, „Dalej”): Humming Corn (kukurydza nuci przy wietrze albo gdy gracz podejdzie: krótkie, nucone frazy, kilka wysokości, żeby rośliny obok siebie składały się w melodię) i Chór drzew (pieśni w klimacie rdzennych Amerykanów, nocą przy wysokiej Równowadze). Na razie tylko pomysł: zrobić, gdy funkcja wejdzie do planu.
- [ ] **Dron nawadniający** (maszyny farmy, w grze od 2026-11-15; dziś podlewa dźwiękiem `water`, tankuje `fill`, lata bezgłośnie): cichy szum silniczka w pętli (3D, w świecie) i krótki dźwięk podlewania. Efekty.

### Grzybowy Las, etap 1 (dopisane 2026-11-20, plan: `docs/Grzybowy_Las_etap1.md`)

- [ ] **Tło lasu, dzień i noc** (`amb_forest_day`, `amb_forest_night`): wilgotna cisza, kapanie, skrzypienie olbrzymich grzybów jak stare statki, daleki szum; nocą rzadsze, głębsze. Pętle 30–60 s bez szwu. Podpięcie: `Sfx.set_ambience(&"forest")` w `mushroom_expedition.gd` (dziś gra tło łąki).
- [ ] **Muzyka lasu** (wyprawa): tajemnicza, „mokra”, dużo pogłosu (marimba/kalimba, smyczki flażoletami, niskie dęte), dwie warstwy jak na łące: spokojna i napięta (Przebudzenie ≥ 50, reżyser częściej wypuszcza stworzenia). Pętla 2–3 min.
- [ ] **Wioska Sporekinów**: ciepła, mała, „ludowa” (fujarki, drewniane perkusjonalia, nucenie), pętla 60–90 s, gra tylko w strefie wioski.
- [ ] **Rot Shepherd** (mini-boss na Słonecznej Polanie): pasterska melodia na fujarce, która psuje się (rozstrojenie, zgnilizna), z rytmem; ok. 90 s pętla.
- [ ] **The Puffking** (boss): sprawdzić „Boss Rodeo” / „Rodeo Rave” / „Stampede”; jeśli żaden nie pasuje, osobny utwór: ciężki, „gumowy” bas, sapanie purchawki w rytmie, faza 2 szybsza.
- [ ] Efekty: pękający kokon z grzybni (mokre rozdarcie + szelest nitek, słyszalny z kierunku), pisk i trzepot sporonietoperzy, chrobot Spore Ticka po skale, puff purchawki (chmura zarodników), uderzenie Hammer Capa (dziś zastępczo `boom`), oddech/pomruk Rot Shepherda, „mowa” Sporekinów (krótkie, miękkie, pytające dźwięki-emocje).

### Bagna Mgieł, etap 1 (dopisane 2026-11-21, szkic: `docs/Bagna_Mgiel_szkic.md`, plan: `docs/Bagna_Mgiel_etap1.md`; bagno testowe już jest w grze)

- [ ] **Tło bagna, dzień i noc** (`amb_marsh_day`, `amb_marsh_night`): w dzień rechot żab w oddali, bzyczenie owadów, plusk, bulgotanie gazu, wiatr w trzcinach; nocą cykady i świerszcze, pojedyncze nawoływania ptaków, kapanie, cisza nad wodą. Pętle 30–60 s bez szwu. Podpięcie: `Sfx.set_ambience(&"marsh")` w `marsh_expedition.gd` (dziś gra tło łąki).
- [ ] **Kroki w wodzie** (`step_water`, kilka wersji): chlupot w płyciźnie i cięższe brodzenie w głębi (ew. `step_wade`). Dziś zwykłe kroki po trawie.
- [ ] **Muzyka bagna** (wyprawa): „zgnilizna i miód”: leniwa, wilgotna, trochę bluesowa/bayou (slide gitara, harmonijka w oddali, niskie smyczki, kontrabas), dwie warstwy jak na łące (spokojna i napięta przy Przebudzeniu ≥ 50). Pętla 2–3 min.
- [ ] **Bonepicker** (mini-boss na Kościanym Kurhanie): wietrzny, wysoki, „sępi”: świst wiatru, suche kościane perkusjonalia (klekot), smyczki pod górę przy nurkowaniu; faza 2 cięższa, rytm skrzydeł. Pętla ok. 90 s.
- [ ] Efekty Bonepickera (w grze od 2026-11-26, dziś zastępczo `roar` przy przebudzeniu, krzyku przed nurkowaniem i lądowaniu, `dash` przy uderzeniu i biciu skrzydłami, `throw` przy rzucie kością): ochrypły krzyk sępa (przebudzenie, zapowiedź nurkowania), narastający świst nurkowania, łopot ciężkich skrzydeł (start, bicie skrzydłami z falą), brzęk/szelest kradzieży z plecaka, suchy klekot rzucanej kości i jej rozbicia o żebro. 3D, w świecie.
- [ ] **Bogmaw Elder** (boss na arenie): ciężki, mokry, bayou-groza: niski kontrabas i tuba, bulgoczący rytm, harmonijka jak ryk; faza 2 (grzęzawisko) wolniejsza i cięższa, z nagłymi uderzeniami przy wyskokach. Sprawdzić najpierw „Boss Rodeo” / „Stampede”. Pętla 2 min.
- [ ] Efekty etapu 1: wynurzenie stworzenia z wody (bąble, plusk; zamiast kokonu w lesie, słyszalne z kierunku), przyssanie i odpadnięcie pijawki (mlaśnięcie), bzyczenie i cięcie Razorwinga, nadymanie i syk chmury Puffer Froga, klekot dzioba i uderzenie Stilt Shoebilla, syk Bog Basiliska i bieg po wodzie, sięganie po Bog Iron pod wodą, świst nurkującego Bonepickera i trzepot skrzydeł, ryk i kłapnięcie Bogmawa (w grze od 2026-11-26: dziś zastępczo `roar` przy przebudzeniu, wyskoku i ryku, `bite` przy kłapnięciu, `boom` przy wybrzuszeniu; potrzebne też: bulgot krążącego pod błotem, mlaśnięcie chwytu, fala ryku, plusk zanurzenia), bulgot wybrzuszenia błota przed wyskokiem, bańki gazu na wodzie, ogniki (cichy, ciepły szum), skrzypienie martwych pni.

## Drobne poprawki w istniejących

- [ ] „Star Rodeo”: sprawdzić werbel VSCO (ma ton A#, w „Hoedown Circuit” przestrojony o +1).
- [ ] „Boss Rodeo”, „Rodeo Rave”: przebudować po poprawce głośności w `sc_song.py` (dziś są trochę za ciche / inaczej głośne).
- [ ] Okrzyk „iiihaaa”: jeśli autor nagra własny, podmienić syntezowany `yeehaw.wav` we wszystkich utworach, które go używają.

## Zrobione

(na razie nic z tej listy)
