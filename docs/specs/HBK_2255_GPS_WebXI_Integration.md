# HBK 2255 GPS — Custom App Integration (Web-XI / Open Interface)

## Goal
Read the HBK 2255's GPS coordinates, display their availability, and associate location with each noise measurement. **Use SLM GPS as the primary source**; label phone/manual alternatives separately.

## SLM setup
On the instrument: **System settings → Advanced settings → Service mode → Enabled**, then **GPS location → Enabled**. Enable **About data view** to inspect latitude/longitude on the SLM screen. Connect through Web-XI (Wi-Fi or USB/Ethernet) and verify the **BZ-7400 Open Interface** licence.

## Three GPS statuses (app-defined)
| Status | Meaning | UI values |
|---|---|---|
| **1. GPS Enabled** | GPS setting is on; reception is not guaranteed. | `On / Off / Unknown` |
| **2. GPS Fix Acquired** | A recent valid position was acquired. | `Current / Waiting / Stale / Unknown` |
| **3. GPS Coordinates Saved** | Coordinates were actually linked to the measurement and persisted. | `Saved in App / Saved in SLM / Not Saved / Unknown` |

**Important:** These are logical app statuses, **not three confirmed Web-XI fields**. Do not claim a current fix just because coordinates are visible; they might be old. If the API lacks a timestamp/fix indicator, show `Unverified` or `Unknown`.

## GPS panel and buttons
Display **latitude, longitude, location source, position timestamp/age, accuracy (if supplied), measurement ID**, and the three statuses.

- **Refresh GPS** — request the latest SLM GPS data through a *verified* Web-XI endpoint. Refreshing an API value **does not make the receiver lock faster**.
- **Retry GPS** — automatically retry a supported read every 5–10 seconds until a fresh fix is obtained or a timeout occurs. Do **not** label this “Force GPS Fix.”
- **Save GPS Now** — immediately attach the most recent **verified** position to the current measurement in the **custom app database**, then confirm it was saved. This **does not necessarily alter the native SLM measurement file**.
- **Use Phone GPS** / **Enter Coordinates** — optional, explicitly labelled fallbacks if SLM GPS is slow/unavailable; record their source and capture time.

## Implementation rules
1. Confirm which GPS setting, coordinates, timestamps, accuracy, and fix data are **actually exposed** by the installed firmware's Web-XI API. Do not invent endpoint names.
2. Attempt GPS capture at **measurement start and stop**; optionally poll in between. If coordinates appear only after a delay, allow retries and offer **Save GPS Now** for app-side metadata.
3. Store `measurement_id`, `lat`, `lon`, `source`, `position_time`, `app_capture_time`, `accuracy_m`, `fix_verified`, and `saved_to` (use `null` when unsupported).
4. Flag stale coordinates using a configurable age limit (e.g., **60 seconds**, an **app rule**, not an HBK specification). Never silently treat old values, `(0,0)`, or phone/manual positions as current SLM fixes.
5. Distinguish **saved in the app** from **GPS actually present in the SLM's stored measurement**; verify each separately.

## Limitation and field advice
HBK documents **2255 GPS for time/location**, the instrument's **About data** coordinate display, and **Web-XI REST/JSON/WebSocket** integration. However, the public specifications checked do **not confirm a particular GPS Web-XI endpoint, satellite-lock status, or a “force new GPS fix” command**. Check HBK's protocol guide and test the actual SLM/firmware. For slow reception, move the SLM to an open-sky location and allow acquisition time; a software refresh cannot force satellites to be found faster.

**References:** HBK product data **BP 2679**, Enviro Noise Partner user guide **BN 2375**, Open Interface product data **BP 2635**, and HBK's **Open-Interface-for-Sound-Level-Meter** GitHub repository.
