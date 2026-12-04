# Stage 11 scenario catalog

All profiles use the saved Stage 8 intervals and the canonical six-feature order. At the end of a non-mixed profile, target values sit at least 10% of the stored interval width beyond the requested boundary. Smooth ramps mean early samples can still be within range. A detected anomaly is determined by Stage 8, not by the profile label.

| Scenario | Intended sensor behavior | Existing inspection mapping |
|---|---|---|
| `within_reference` | Mid-interval values with modest smooth seeded variation | None expected |
| `cooling` | Coolant pressure and temperature above upper boundaries | Cooling system |
| `lubrication` | Oil pressure below lower and oil temperature above upper boundaries | Lubrication; lubrication and cooling systems |
| `fuel_low` / `fuel_high` | Fuel pressure below / above boundary | Fuel supply system |
| `engine_speed_low` / `engine_speed_high` | Engine speed below / above boundary | Engine speed control |
| `multiple` | Several simultaneous high and low excursions | Per-sensor Stage 8 mappings |
| `mixed` | Ten-second within, cooling, lubrication, fuel-high, multiple, and recovery phases | Per-sensor Stage 8 mappings |

With the default 60-second duration and one-second interval, samples are timestamped at simulation times 0 through 59 seconds (60 samples). The phase containing time 50–59 seconds is recovery; the 60-second endpoint is the exclusive end of the run. Choose a whole-number duration and interval for predictable phase coverage. The model predicts every sample independently; no scenario is assigned a class.
