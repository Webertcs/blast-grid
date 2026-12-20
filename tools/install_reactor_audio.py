from pathlib import Path
import shutil
import sys
import wave

source = Path(sys.argv[1] if len(sys.argv)>1 else r"D:\DESENVOLVIMENTO\SFX_TESTES")
dest = Path(__file__).resolve().parents[1] / "assets/reactor_audio_local"
dest.mkdir(exist_ok=True)
(dest / ".gdignore").touch()
bank = dict(
    cannon='plasma-cannon-blast',
    step='MGSFX_Mech_Footstep_Heavy_01',
    impact='EXPLDsgn_Explosion Rumble Distorted_01',
    hum='AMBIENCE_UNDERGROUND_POWER_STATION_LOOP',
    servo='MGSFX_Mech_ServoLong_01',
    hiss='MGSFX_Mech_HydraulicHiss_01',
    charge='weapon-charge-up',
    rail='railgun-shot',
    tesla='tesla-coil-arc',
    shield='SCIEnrg_Shield Activate Deactivate_02',
    mine='MECHClik_Mine Deploy_02',
    alarm='Old Terminal Alarm Loop',
    overload='overcharge-failure',
    orb='ion-cannon-blast'
)
files = list(source.rglob("*"))
for key, name in bank.items():
    clip = next((f for f in files if f.name == name + ".wav"), None)
    if clip:
        # Python 3.12 reads WAVE_FORMAT_EXTENSIBLE PCM. Godot needs a classic header.
        with wave.open(str(clip)) as src, wave.open(str(dest / (key + ".wav")), "wb") as out:
            out.setparams(src.getparams())
            out.writeframes(src.readframes(src.getnframes()))
    else:
        print("Missing", name)
for i, f in enumerate(files):
    if f.name in ("LICENSE.txt", "Shapeforms Audio License Agreement.pdf"):
        shutil.copyfile(f, dest / f"{i}-{f.name}")
