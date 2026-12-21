"""Blast Grid / Cold March. Original synthesis, no samples. Run from project root
with NumPy, then Godot --headless --script tools/pack_cryo_score.gd.
"""
from pathlib import Path
import wave
import numpy as np

R = 44100
rng = np.random.default_rng(621)
mix = np.zeros((15*R, 2))
tau = 2*np.pi


def segment(start, length):
    i = round(start*R)
    dest = mix[i:i+round(length*R)]
    return dest, np.arange(len(dest))/R


def add(dest, signal, pan):
    dest[:, 0] += signal*np.sqrt(1-pan)
    dest[:, 1] += signal*np.sqrt(1+pan)


def play(kind, start, length, midi, level, pan=0):
    dest, t = segment(start, length)
    freq = 440*2**((midi-69)/12)
    attack, tail, spread = {
        'horn': (.072,.16,.32), 'bow': (.043,.12,.52),
        'bass': (.024,.15,.09), 'pulse': (.008,.095,.27)
    }[kind]
    env = np.minimum(1,t/attack)*np.clip((length-t)/tail,0,1)
    if kind == 'pulse':
        env *= np.exp(-14*t)
    for side in [-1,1]:
        # Independent attacks, pitch drift and vibrato across the section.
        phase = tau*freq*(t*(1+side*.0023) + .00009*np.sin(t*32+rng.uniform(0,6))
                          + .00055*np.exp(-t*34))
        voice = np.zeros_like(t)
        for h in range(1, 17):
            if kind == 'horn':
                # Brassy formant that opens as the note speaks.
                gain = (1+1.9*np.exp(-((h*freq-810)/520)**2))/h**1.12
                gain *= .28 + .72*env**(h*.24)
            elif kind == 'bow':
                gain = (1+.5*np.sin(h*4))/h**1.24
            elif kind == 'bass':
                gain = 1/h**1.45
            else:
                gain = 1/h**1.9
            voice += gain*np.sin(h*phase+rng.uniform(-1,1))
        add(dest, .5*level*voice*env, pan+side*spread)


def drum(start, level, pitch=52, pan=0):
    dest, t = segment(start, 1.42)
    # Membrane resonance, descending body and a short mallet strike.
    phase = tau*(pitch*t + 2.5*(1-np.exp(-32*t)))
    body = sum(np.sin(phase*h)*a*np.exp(-t*d)
               for h,a,d in [(1,1,4.7),(1.59,.45,7),(2.14,.34,10),(3.2,.23,17)])
    hit = np.convolve(rng.normal(size=len(t)), np.ones(9)/3, 'same')
    add(dest, level*(body+.41*hit*np.exp(-48*t))*np.minimum(1,t*450), pan)


# The rising fifth and minor third return over a darker bass at the title.
for start, length, pitch in [(0, .8, 62),(.75,.3,67),(1,.84,69),(1.75,.32,72),
                              (2,1.18,74),(3,.55,72),(3.5,.52,69),
                              (12.3,.52,62),(12.73,.48,69),(13.1,1.74,74)]:
    play('horn', start, length, pitch, .49, -.12)
    play('horn', start+.018, length, pitch-12, .32, .16)

for start, length, chord in [(0,2,[38,45,53]),(2,2,[34,41,50]),
                             (4,2,[38,45,53]),(6,2,[36,43,51]),
                             (8,2.16,[34,41,50]),(10.16,1.86,[33,40,46]),
                             (12.3,2.66,[38,45,50,53,64])]:
    intensity = .61 if 4 <= start < 8 else 1
    play('bass', start, length, chord[0], .5*intensity)
    for i, pitch in enumerate(chord):
        play('bow', start, length, pitch+12, .185*intensity, .17*i-.28)
        if start >= 8 or start < 4:
            play('horn', start, length, pitch, .22 if start < 10 else .32)

for beat in (0,1.5,2,2.75,3.5,8,9,9.75,10.16,11,11.5,12.3):
    drum(beat, 1.15 if beat in (0,10.16,12.3) else .72)
    drum(beat+.035, .48, 86, -.35)
for i in range(8):
    drum(4+i*.5, .53 if i%2==0 else .36, 70, (-1)**i*.2)
for i in range(32):
    beat = 4+i*.25
    pitch = [50,57,62,65,57,62,65,69][i%8]
    if i >= 16:
        pitch = [46,53,58,65,57,64,65,70][i%8]
    play('bow', beat, .247, pitch, .26+i*.009, -.19)
    play('pulse', beat+.12, .18, pitch+12, .13, .33)
    if i >= 16:
        play('bow', beat+.125, .18, pitch+7, .18, .17)
        drum(beat, .12+(i-16)*.021, 115, (-1)**i*.4)

# Industrial pressure rise and diffuse stereo hall.
for start, length, volume in [(7,1.45,.042),(9,1.16,.074),(10.4,1.9,.135)]:
    dest, t = segment(start, length)
    wind = np.convolve(rng.normal(size=len(t)),np.ones(14)/4,'same')
    add(dest, volume*wind*(t/length)**2*np.minimum(1,(length-t)*35),0)
for channel in mix.T:
    ir = rng.normal(size=R)*np.exp(-np.arange(R)*4/R)
    ir[:1600] = 0
    ir *= .27/np.linalg.norm(ir)
    channel += np.fft.irfft(np.fft.rfft(channel,2**20)*np.fft.rfft(ir,2**20))[:len(channel)]

# Gentle bus compression, stereo linked, followed by a soft peak ceiling.
power = np.mean(mix.reshape(-1,441,2)**2,axis=(1,2))
rms = np.sqrt(np.convolve(power,np.ones(19)/19,'same'))
gain = np.minimum(1.35, .49/(.08+rms)**.72)
mix *= np.interp(np.arange(len(mix))/441,np.arange(len(gain)),gain)[:,None]
mix = .90*np.tanh(mix)
mix *= np.clip(np.arange(len(mix)) / (.032*R),0,1)[:,None]
mix *= np.clip(np.arange(len(mix))[::-1] / (.86*R),0,1)[:,None]
assert np.isfinite(mix).all()
Path('.godot/qa').mkdir(parents=True,exist_ok=True)
with wave.open('.godot/qa/cryo_score.wav','wb') as wav:
    wav.setparams((2,2,R,0,'NONE','NONE'))
    wav.writeframes((32767*mix).astype('<i2').tobytes())
