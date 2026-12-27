# Danger: plan zamiany Przebudzenia i Uwagi planety

Stan na 2026-12-27. **Wdrożone w kodzie 2026-12-27.** Kolumna „dziś” w tabelach opisuje stan sprzed zmiany. Liczby „dziś” pochodzą z kodu, nie z grania.

**W skrócie:** co 5 minut wyprawy Danger rośnie o 1 poziom, a wrogowie zadają o 15% więcej obrażeń. Poziomów jest bez końca. Burza i przymusowy koniec wyprawy znikają. Najazdy na bazę mają stałą siłę.

## Decyzje autora

Przekazał Zarządca Poziomami 2026-12-27. Zastępują wcześniejszy pasek 0–100 i obrażenia do ×2.

- Wzorem jest Risk of Rain 2, a gra ma być trudna.
- Co 5 minut +1 poziom i +15% obrażeń wrogów. Procenty się dodają, bez górnego limitu.
- Dotyczy też bossów i mini-bossów. Siła bossa ustala się na początku walki; po odejściu na dłużej ustala się od nowa.
- Każda wyprawa startuje od zera, także łąka II.
- Wyprawa nie ma limitu czasu.
- Pogoda nie zmienia się z czasem, a wrogów nie przybywa szybciej.
- Posiłki, które spowalniały Przebudzenie, wydłużają czas do następnego poziomu.

**Do potwierdzenia:** poziomy, na których stwory robią się czujniejsze (punkt 1).

## 1. Co dziś zależy od obu mechanik

### Przebudzenie

| Co | Dziś | Po zmianie |
|---|---|---|
| Wzrost z czasem | 0,25/s, pełne po 6 min 40 s | poziom co 5 minut, jedyne źródło |
| Zbieranie | +2 zwykłe, +12 rzadkie | znika, razem z napisem |
| Zabijanie | Thornback +8, stwór od reżysera +2, Rimeweaver +2 | znika, razem z napisem |
| Bossowie | +15, Rot Shepherd +10 | znika |
| Łąka II | start od 10 | start od 0 |
| Posiłki | Crystal Tea ×0,75, Moon Tea ×0,6, Mist Brew ×0,5 | te same liczby, opis np. „Danger 25% slower” |
| Reżyser wrogów | 0,6 punktu/s na starcie, 1,2 przy 50, 3,6 przy 100 | stałe 0,6. Limity stworów (12, na Szczytach II 14, III 16) i szybsze tempo na Szczytach II (+30%) i III (+45%) bez zmian |
| Thornback | od 50 patroluje i widzi z 10 m zamiast 5; przy 100 poluje z każdej odległości i biegnie o 20% szybciej | te same zachowania od poziomu 1 i 2 |
| Munchery | od 25 objadają dzikie krzewy | od poziomu 1 |
| Pogoda | gęstnieje przy 50, 75 i 100 | znika (punkt 2) |
| Koniec wyprawy | przy 100: 1 obrażenie/s i porażka po 90 s | znika |

### Czujność stworów: propozycja

| Poziom | Czas | Co się zmienia | Dawny próg i czas bez zdarzeń |
|---|---|---|---|
| 0 | 0–5 min | Thornback śpi, Munchery nie ruszają krzewów | 0 |
| 1 | od 5 min | Thornback patroluje i widzi z 10 m; Munchery objadają krzewy | 50 po 3:20, Munchery 25 po 1:40 |
| 2 | od 10 min | Thornback poluje z każdej odległości i biegnie o 20% szybciej | 100 po 6:40 |

Wyżej nic nie dochodzi, rosną tylko obrażenia. Dziś czujność z czasem ma tylko Thornback, więc na innych mapach te poziomy zmieniają same obrażenia. Nowych zachowań nie dodaję.

### Uwaga planety

| Co | Dziś | Po zmianie |
|---|---|---|
| Wzrost i spadek | rośnie za wywiezione rzeczy, −5 po skromnej wyprawie | znika |
| Przyrost Niepokoju fauny | 15 + Uwaga/2 na cykl | stałe 15: pierwszy najazd po 3 cyklach, następne co 7 |
| Szkodniki w najeździe | 3 + Uwaga/20 | stałe 3 |
| Nazwa najazdu | od 50 „Great Muncher Swarm” | zawsze „Muncher Swarm” |
| Napisy | raport po wyprawie, ekran przygotowania, baza wiedzy | znikają; zostaje „Raid in …” |
| Zapis gry | pole `planet_attention` | przestaje być zapisywane, a w starym zapisie jest pomijane |

Stałe 15 i 3 to dzisiejsze wartości przy Uwadze 0. Najazdy będą więc trochę łagodniejsze niż teraz.

## 2. Burza i zła pogoda

**Co ją włącza:** tylko progi 50, 75 i 100 Przebudzenia, w `expedition.gd`. Innego wyzwalacza nie ma.

**Co od niej zależy:** mgła, światło, niebo, chmury oraz obrażenia i odliczanie przy 100. Nie znalazłem rośliny, znajdźki, stwora ani bossa, który potrzebuje burzy. Osobno działają i zostają bez zmian:

- noc: nocne znajdźki, Lumimoth, Drifter;
- mgła łąki II;
- śnieżyca na szczycie i wycie Hoarfrost;
- zamiecie na Szczytach II i III, które mają własny zegar.

**Rekomendacja: usunąć burzę z wyprawy i nic nie wstawiać w zamian.** Kolory burzy w `day_night.gd` i `land_look.gd` zostają nieużywane w grze. Korzystają z nich testy wyglądu, a pliki należą do pracy nad stylem.

## 3. Obrażenia

### Wzór

`poziom = pełne minuty / 5`, `mnożnik = 1 + 0,15 × poziom`

Długość poziomu (300 s) i przyrost (0,15) to dwie stałe obok siebie w `run_state.gd`. Obrażenia skaczą przy zmianie poziomu, a nie rosną między poziomami.

| Czas bez posiłku | 0–5 min | 5 min | 10 min | 15 min | 20 min | 30 min |
|---|---|---|---|---|---|---|
| Poziom | 0 | 1 | 2 | 3 | 4 | 6 |
| Obrażenia | bez zmian | +15% | +30% | +45% | +60% | +90% |

Jeden poziom z posiłkiem trwa: Crystal Tea 6:40, Moon Tea 8:20, Mist Brew 10:00.

### Po ilu ciosach gracz pada

Zdrowie 100, bez leczenia. Kolumna „0 min” to także stan dzisiejszy, bo dziś obrażenia nie rosną.

| Zwykły wróg | Cios | 0 min | 5 min | 10 min | 20 min | 30 min |
|---|---|---|---|---|---|---|
| Rotling | 10 | 10 | 9 | 8 | 7 | 6 |
| Thornback | 15 | 7 | 6 | 6 | 5 | 4 |
| Bog Basilisk, Rot Thornback | 18 | 6 | 5 | 5 | 4 | 3 |
| Driftroller, najmocniejszy zwykły | 25 | 4 | 4 | 4 | 3 | 3 |

| Boss albo mini-boss, czas rozpoczęcia walki | Cios | 0 min | 5 min | 10 min | 20 min | 30 min |
|---|---|---|---|---|---|---|
| Rot Shepherd, fala | 15 | 7 | 6 | 6 | 5 | 4 |
| Puffking, Bogmaw | 22 | 5 | 4 | 4 | 3 | 3 |
| Hjaltar, wyskok; lawina Matrony | 30 | 4 | 3 | 3 | 3 | 2 |

Najmocniejszy pojedynczy cios w grze to 30. Z pełnego zdrowia zabiłby jednym trafieniem dopiero od poziomu 16, czyli po 80 minutach.

**Chwyt Bogmawa:** ugryzienie 22 i do 40 obrażeń przez 5 s, jeśli gracz się nie wyrywa. Taki pełny chwyt zabija od poziomu 5, czyli po 25 minutach. Trzy dashe go przerywają, więc zostawiłbym go bez wyjątku.

**Ryzyko: krótkie wyprawy będą łatwiejsze niż dziś.** Przez pierwsze 5 minut wrogowie biją tak samo jak teraz, a znika burza, limit czasu i coraz szybsze dosyłanie wrogów. Po 10 minutach Driftroller nadal potrzebuje 4 ciosów. Jeśli po graniu będzie za łatwo, najpierw skróciłbym poziom, np. do 3 minut.

### Jedno miejsce w kodzie

Nowa metoda gracza: `Player.take_enemy_damage(...)`. Mnoży obrażenia i woła zwykłe `take_damage`. Mnożnik podaje `RunState`; w bazie i na arenie walki wynosi ×1.

| Z mnożnikiem | Bez mnożnika |
|---|---|
| ciosy przez wspólne `ForestCreature._hurt` | zimno i odmrożenie |
| ciosy Thornbacka, Driftera, Stilt Shoebilla i Hammer Capa | upadek, cienki lód, szczeliny |
| pijawki, chmura Puffer Froga, wybuch małej purchawki | lawina na stoku i przewracający się serak |
| kość Bonepickera, chwyt i ryk Bogmawa, fala Rot Shepherda, chmura Puffkinga | pocisk gracza odbity od Prism Wardena |
| gejzery Steamtuska, sople i lawina Matrony w hali, Hjaltar w tunelu | |

Lawina na stoku i lawina Matrony mają dziś wspólny kod (`_front_hits`), więc trzeba je tam rozróżnić. Test przejrzy `scripts/expedition` i zgłosi każde bezpośrednie `take_damage` na graczu spoza listy „bez mnożnika”. Dzięki temu nowy wróg nie ominie zasady.

### Mnożnik w walce z bossem

1. Boss się budzi: gra zapamiętuje poziom z tej chwili.
2. Do końca walki działa on na wszystkie obrażenia od wrogów, także na młode, kości i sople. Reżyser i tak nie dosyła wtedy stworów.
3. Danger rośnie dalej, ale wyższy poziom zacznie działać dopiero po walce.
4. Walka kończy się śmiercią bossa, jego powrotem do snu albo gdy gracz jest dalej niż 60 m przez 10 s. Ponowne podejście ustala poziom od nowa.

Punkt 4 jest potrzebny, bo większość bossów po obudzeniu nie zasypia. Bez niego można by obudzić bossa na starcie i zachować poziom 0 na całą wyprawę. Liczby 60 m i 10 s trzeba sprawdzić w grze; największa arena, hala Matrony, ma 54 m średnicy.

## 4. Jak gracz to zauważy

Szkic: `art/source/sketches/danger_2_bar.jpg`, przyjęty przez autora 2026-12-27 **na początek**. Cały interfejs będzie jeszcze zmieniany, więc wskaźnik ma być prosty i łatwy do wymiany, bez dopieszczania.

- **Wskaźnik:** napis „Danger” z numerem poziomu i pasek, który napełnia się do następnego poziomu. Zastępuje pasek „Awakening”.
- **Zmiana poziomu:** krótki błysk, pasek zaczyna od zera, a napis, np. „Danger 3”, na chwilę rośnie. Znika „The predator is awake”, bo pokazuje się też na mapach bez Thornbacka.
- **Kolor:** od żółtego przez pomarańczowy i purpurę do ciemnego fioletu na poziomie 6 i wyżej. Nie myli się z czerwonym zdrowiem.
- **Walka z bossem:** przy nazwie bossa stoi poziom, z którym bije.
- **Dźwięk:** zastępczo `alarm` przy każdej zmianie poziomu. Do `Dzwieki_do_dodania.md` trafi „Nowy poziom Danger” zamiast „Ostrzeżenia Przebudzenia 25”.

## 5. Pliki

### Kod

| Obszar | Pliki |
|---|---|
| Zegar i mnożnik | `run_state.gd`, `expedition.gd`, `player.gd` |
| Zdarzenia bez wpływu | `expedition_interaction.gd`, `marsh_expedition.gd`, `mushroom_expedition.gd`, `peaks_expedition.gd`, `peaks_stage2.gd`, `peaks_stage3.gd` |
| Reżyser i zachowanie | `spawn_director.gd`, `creature.gd`, `critter.gd` |
| Obrażenia | `forest_creature.gd`, `stilt_shoebill.gd`, `hammer_cap.gd`, `leech_swarm.gd`, `toxic_cloud.gd`, `mini_puff.gd`, `bone_throw.gd`, `bogmaw_elder.gd`, `rot_shepherd.gd`, `puffking.gd`, `geyser.gd`, `ice_hall.gd`, `glacier_wyrm.gd` |
| Napisy | `expedition_hud.gd`, `hud.gd`, `expedition_prep.gd`, `notebook_theme.gd`, `meals.gd`, `codex.gd` |
| Baza | `game_state.gd`, `raid.gd`, `farm.gd`, `main.gd` |
| Same komentarze | `pickup.gd`, `bonepicker.gd` |

### Testy i dokumenty

- **Nowy `test_danger`:** poziom co 5 minut i brak górnego limitu; zdarzenia nie podnoszą Danger; łąka II od zera; pogoda bez zmian i brak porażki po czasie; czujność na poziomach 1 i 2; stałe tempo reżysera; mnożnik dla ciosu, pocisku, kałuży i bossa; blokada w walce i jej koniec; środowisko bez mnożnika; posiłki wydłużają poziom.
- **Do poprawy:** `test_expedition`, `test_controls`, `test_progress`, `test_forest`, `test_data`, `test_game_state`, `test_base_defense`, `test_peaks2`, `test_peaks3`. Stary zapis z `planet_attention` sprawdzi `test_game_state`.
- **Skrypty pomocnicze:** `_forest_look_game.gd`, `_forest_look_stage.gd`, `_peaks_look_stage.gd` używają starych nazw.
- **Dokumenty:** `README.md`, `ToDo.md`, `Dzwieki_do_dodania.md`, wpis w `Pomysly_notatnik.md`.

### Co zmieniają teraz inni (`git status`, 2026-12-27)

| Plik | Czyja praca | Co robić |
|---|---|---|
| `tests/test_forest.gd` | las | jedyny plik kodu z mojej listy, który jest teraz zmieniony; uzgodnić małe poprawki |
| `docs/Pomysly_notatnik.md` | zmieniony, autor zmian nieustalony | dopisać pod dzisiejszą datą, po uzgodnieniu |
| `tests/_forest_look_*.gd` | las, w toku | zmianę nazw uzgodnić z agentem lasu |

Pozostałe pliki z listy nie mają teraz niezapisanych zmian. Przed etapem 2 sprawdzę to ponownie, zwłaszcza `farm.gd` i `main.gd`.

## Kolejność etapu 2

1. Sygnał Zarządcy (szkic już przyjęty).
2. Zegar, usunięcie zdarzeń i burzy, stałe tempo reżysera.
3. Mnożnik i blokada w walce z bossem.
4. Usunięcie Uwagi i stałe najazdy.
5. Testy, pełne `tests/run_tests.ps1`, dokumenty.
6. Wskaźnik według szkicu.
