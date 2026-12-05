# Égi Fosztogatók

Űrkalóz-rablás egy száguldó teherhajón, 2–6 játékosnak. Programozós lapjátszás: mindenki előre kijátssza az akciólapjait egy közös paklira, aztán a lapok sorban végrehajtódnak – és addigra a többiek lépései már összekuszálhatták a terveidet.

- **Hat karakter** saját képességgel (Kira, Bruno, Zéta, Volt, Mira, Oszi), hat akciólap-fajta, őrrobot, fordulókártyák és események (meteorraj, vészfékezés, riasztás…).
- **Játékmódok:** gép ellen, többen egy gépen (titkos kéz, átadással), online szoba szobakóddal (Parthenon-fiókkal).
- **Gyakorlójáték** lépésenkénti tippekkel az első rabláshoz, **érmek** a Statisztika képernyőn.
- **Platformok:** Windows, macOS, böngésző, Android – a [ParthLauncherből](https://parthlauncher.hu) is indítható.

## Szabályok röviden

1. **Tervezés:** mindenki 6 lapot húz, és a forduló köreinek megfelelően sorban kijátszik egy lapot a közös paklira (nyílt, rejtett, dupla vagy fordított kör), vagy húz 3 lapot.
2. **Rablás:** a közös pakli lapjai a kijátszás sorrendjében végrehajtódnak; mindenki a saját lapjánál dönti el, hogyan hajtja végre (hová lép, kit lő, mit vesz el).
3. A lövés sérüléslapot ad a célpont paklijába, ami eltömíti a kezét.
4. Öt forduló után a legtöbb zsákmány nyer; a legjobb lövész +1000-et kap.

## Fejlesztés

- Godot 4.7, GDScript. Szabálymotor: `scripts/szabaly.gd`, tesztek: `godot --headless --audio-driver Dummy -s res://tests/teszt.gd` (szabályok) és `-s res://tests/felulet.gd` (szünet, Esc/vissza-gomb, atomikus mentés, a gyakorlójáték végigjátszása).
- Hangok és zene: `python tools/hangok.py` → `audio/` (programból készültek).
- Kiadás: egy `vX.Y.Z` címke elindítja a `.github/workflows/kiadas.yml`-t.

A Nunito betűtípus SIL Open Font License alatt (`fonts/OFL-Nunito.txt`).
