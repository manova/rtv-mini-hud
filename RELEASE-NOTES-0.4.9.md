# Mini HUD 0.4.9

- Fixes the kill counter going unavailable on direct player kills through the reviewed AI Director 1.19 subclass, when Mini HUD can verify the final blow.
- AI Director bleed-outs without verifiable attribution still make Mini HUD's count unavailable rather than guessing. Grenades were covered in a modeled fixture, not in the live AI Director test.
- The clock, trader timer and display settings are unchanged. To use AI Director's kill count alongside Mini HUD's clock, turn off **Show kill counter** in Mini HUD's Mod Configuration Menu.

Live smoke: two direct weapon kills counted 0 → 1 → 2 on Road to Vostok 0.2.3.1, Metro 3.5.0 and AI Director 1.19 with bleeding off. This is not blanket compatibility with other AI Director versions or mod combinations.
