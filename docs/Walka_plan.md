# Walka: arena testowa i wybory

Stan: 2026-12-19. Wszystko poniżej działa tylko na arenie. Zwykła gra ma ten sam dash, skok i pistolet co wcześniej.

## Jak uruchomić

```powershell
& "D:\Programy\Godot\Godot_v4.7.2-stable_win64.exe" --path "D:\Projekty\Private\AstroFarmer" res://scenes/levels/combat_lab.tscn
```

Pierwsze uruchomienie może wczytywać się dłużej, bo kompilują się shadery.

| Klawisz | Co robi |
|---|---|
| 1-7, kółko | broń |
| PPM (przytrzymaj) | luneta snajperki |
| LPM | atak (Thorn Lance: przytrzymaj i puść) |
| Shift, Spacja, Ctrl | dash, skok, bieg (w powietrzu: uderzenie w ziemię, gdy wybrany Slam) |
| E | dobicie osłabionego wroga (zasada Harvest) |
| V, B | następny dash, następny skok |
| H, G, K, N | rodzaj wrogów, nowa fala, czyszczenie, zatrzymanie wrogów |
| Tab | panel: wybór wariantów, zasady i suwaki; „Copy to clipboard” kopiuje wszystkie liczby |

Ustawienia zapisują się same i wracają przy następnym uruchomieniu. Głazy to cele treningowe: nie giną i liczą obrażenia na sekundę.

## Ruch

| Dash | Pomysł |
|---|---|
| Roll | obecny: 1 użycie, 2 s odnowienia, bez ochrony |
| **Double Roll** (polecam) | 2 użycia, krótka ochrona przed atakiem, trzyma wysokość w powietrzu |
| Slide | zachowuje pęd, dobrze łączy się ze skokiem |
| Spore Blink | farmer rozpada się w zarodniki i pojawia kilka metrów dalej |

| Skok | Pomysł |
|---|---|
| Single | obecny |
| **Double Jump** (polecam) | drugi skok w powietrzu, szybsze opadanie |
| Double + Glide | przytrzymana Spacja: powolne opadanie |
| Double + Slam | Ctrl w powietrzu: uderzenie w ziemię rani wrogów dookoła |

Double Jump zmienia też mapy: miejsca dziś niedostępne staną się dostępne. Przed dodaniem do gry trzeba sprawdzić ściany kanionu w lesie, klify w Szczytach i fale, które dziś przeskakuje się zwykłym skokiem.

## Bronie

| Broń | Skąd w świecie | Rola |
|---|---|---|
| Pistol | obecny | uniwersalna |
| **Seed Scatter** (polecam) | garść twardych nasion | blisko; odrzut w powietrzu przesuwa farmera |
| Thorn Lance | kolce Thornbacka | ładowana, przebija wszystkich w linii |
| Spore Lobber | strąk z zarodnikami | łuk, wybuch, grupy |
| Arc Coupler | część z robota | prąd skacze między wrogami, łatwe celowanie |
| **Sickle** (polecam) | narzędzie farmera | z bliska, trzy cięcia, trzecie najmocniejsze |

Bronie nie mają jeszcze modeli w ręku. Najpierw wybór, potem szkice do akceptacji. Dźwięki są zastępcze, z obecnej gry.

**Longshot** (snajperka, klawisz 7): przytrzymaj PPM, żeby zajrzeć w lunetę (przybliżenie 6×), potem LPM. Bez lunety nie strzela. Czułe punkty wrogów świecą w lunecie; trafienie w nie zadaje 300% obrażeń. Innymi broniami, którymi się celuje (Pistol, Seed Scatter, Thorn Lance), ten sam punkt daje 200%. Zasada dla wszystkich nowych wrogów: [Wrogowie_zasady.md](Wrogowie_zasady.md).

## Zasady walki

- **Harvest** (polecam): osłabiony wróg świeci na złoto, E go dobija i leczy farmera. Walka pasuje do farmienia i nagradza podejście blisko.
- **Perfect Dodge** (polecam): dash przez atak na chwilę zwalnia czas, a następne trafienie jest mocniejsze. Wymaga dasha z ochroną.
- **Stagger**: dużo obrażeń w krótkim czasie ogłusza wroga.
- **Flow**: zabicie oddaje dash i przyspiesza strzelanie.
- **Attack Queue** (polecam): naraz atakuje najwyżej 2 wrogów, reszta krąży. Pierwszy idzie ten, kto czeka najdłużej; wróg poza ekranem czeka 2 s dłużej. Suwaki: liczba atakujących i przerwa między pozwoleniami.
- **Clear Tells** (polecam): zapowiedź ataku trwa co najmniej 0,7 s (dziś Rotling 0,35, Sporebat 0,5, Shardskipper 0,55, Rimecat 0,8). Wróg rozgrzewa się na czerwono i błyska tuż przed ciosem, na ziemi wypełnia się koło w miejscu uderzenia, a łuk przy celowniku pokazuje atak spoza ekranu.

Kod: `scripts/combat/attack_queue.gd` i `attack_tells.gd`. Stworzenia mają w `ForestCreature` zaczepy `attack_gate`, `tell_min`, `attack_tell()` i `attack_zone()`; w zwykłej grze są puste, więc atakują jak dotąd. Nowy wróg, który ma działać z obiema zasadami, pyta `_may_attack()` przed atakiem, liczy zapowiedź przez `_tell_time()` i nadpisuje dwie ostatnie funkcje.

Do poprawy: na białych stworzeniach (Rimecat, Shardskipper) czerwony żar słabo widać, tam zapowiada głównie koło.

## Co wybrać po testach

1. Dash i skok.
2. Dwie lub trzy bronie, którym warto zrobić modele.
3. Zasady walki.
4. Wygląd błysku i rozpadu (`art/source/sketches/combat_1_hit_dissolve.png`).

## Z branży

- **Wybaczanie:** skok działa jeszcze 0,12 s po zejściu z krawędzi i zapamiętuje klawisz wciśnięty tuż przed lądowaniem. Gracz tego nie widzi, czuje tylko, że gra go słucha. Celeste ma takich sztuczek kilkanaście.
- **Hitstop:** zatrzymanie gry na kilka setnych sekundy przy trafieniu daje poczucie ciężaru. Na arenie to suwak „Hitstop”; ustaw 0 i porównaj.

## Przy przenoszeniu na wyprawy (dopisane 2026-12-23)

- Zapowiedzi ataku (`AttackTells`) i błysk trafienia (`HitFx`) działają dziś tylko w arenie walki. Wyprawy ich nie używają: stwory bagna zapowiadają atak ruchem, oczami, cieniem i bąblami. Czy je tam przenieść, decyduje autor, bo to zmiana rozgrywki.
- Uwaga krytyka kadrów: ostatni jasny błysk zapowiedzi (`smoothstep(0.82, 0.95, tell)` w `hit_flash.gdshader`) wygląda na nowych, mocnych kolorach prawie jak trafienie. Propozycja: nasycony róż lub czerwień, spod której widać kolor stwora, a biel tylko dla trafienia. Musi się odróżniać od różowych roślin bagna.
- Pliki walki prowadzi teraz agent wspólnego wyglądu, bo sesja „Walka” już nie istnieje.
