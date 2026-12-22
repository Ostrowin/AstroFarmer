# Astro Farmer: zasady dla agentów

Roguelite TPP o farmerze na obcej planecie. Godot 4.7, GDScript. Dokumenty: [README.md](README.md), plan prac: [ToDo.md](ToDo.md).

## Wygląd (decyzja autora z 2026-12-22, finalna)

**Bajkowy film z siłą Raymana 2.** Przed pracą nad czymś, co widać, przeczytaj [docs/Styl_graficzny.md](docs/Styl_graficzny.md) i obejrzyj kadry `art/source/look_frames/img/FA_M.jpg`, `MA_M.jpg`, `FO_M.jpg`, `PE_M.jpg`.

- Z filmu: nastrój, mgła, światło zza rzeczy, wielka skala i mały farmer.
- Z Raymana 2: grube proste kształty, malowane tekstury, duże plamy mocnego koloru.
- Jeden kolor rządzi krainą, drugi to mały akcent. Pełne nasycenie na farmie i w lesie, średnie w górach, jeden ton na bagnie.
- Nie proponuj nowych stylów. Jeśli kod, szkic albo starszy opis mówi co innego, wygrywa `Styl_graficzny.md`.
- W grze jest jeszcze stary wygląd. Nie przerabiaj go bez prośby autora.

## Praca

- Każda nowa widoczna rzecz zaczyna się od szkicu do akceptacji.
- Napisy w grze po angielsku i krótkie. Dokumenty i rozmowa po polsku.
- Brakuje dźwięku do czegoś, co dodajesz albo zmieniasz? Podepnij zastępczy i dopisz brakujący do [docs/Dzwieki_do_dodania.md](docs/Dzwieki_do_dodania.md). Nagrania robi autor, sam dźwięków nie twórz.
- Commity robi tylko autor.
- Po większej zmianie w kodzie gry uruchom `tests/run_tests.ps1`.
- Cel: 60 kl./s na GTX 1050 w 1920 × 1080. Jedno okno gry naraz na całym komputerze.
