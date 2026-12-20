"""Render the original relay film cue. Usage: python relay_score.py output.wav"""
import sys
import wave

import numpy as np


RATE = 48000
N = 24 * RATE
TAU = 2 * np.pi


def clock(seconds):
    return np.arange(round(seconds * RATE)) / RATE


def ramp(x):
    x = np.clip(x, 0, 1)
    return x * x * (3 - 2 * x)


def render():
    rng = np.random.default_rng(20261220)
    mix = np.zeros((N, 2))

    def place(start, signal, pan=0):
        i = round(start * RATE)
        signal = signal[:N-i]
        mix[i:i+len(signal)] += signal[:, None] * np.sqrt([1-pan, 1+pan])

    def noise(t, low, high):
        f = np.fft.rfftfreq(len(t), 1 / RATE)
        spectrum = np.fft.rfft(rng.standard_normal(len(t)))
        spectrum *= ramp((f-low*.5)/low) / (1 + (f/high)**4)
        y = np.fft.irfft(spectrum, len(t))
        return y / y.std()

    def air(at, duration, level, low, high, attack, pan=0):
        t = clock(duration)
        env = ramp(t/attack) * ramp((duration-t)/(duration-attack))
        place(at, level * env * noise(t, low, high), pan)

    def strike(at, pitch, level, decay, pan=0, piano=False):
        t = clock(decay*6)
        y = np.zeros_like(t)
        modes = (1, 2, 3, 4, 5, 6, 8, 10) if piano else (1, 1.51, 2.68, 4.13, 6.7)
        for k, mode in enumerate(modes):
            freq = pitch * mode * np.sqrt(1 + .00021*mode**2)
            phase = TAU*freq*t
            partial = np.sin(phase)
            if piano:
                partial = .62*partial + .38*np.sin(phase*1.0019)
            y += partial * np.exp(-t*(1+.44*k)/decay) / mode**1.22
        y += .25 * noise(t, 400, 3500) * np.exp(-t/.012)
        place(at, level*y*ramp(t/(.004 if piano else .001))*ramp((t[-1]-t)/.04), pan)

    def strings(at, length, notes, level, attack=.6, release=.6):
        t = clock(length)
        env = ramp(t/attack)*ramp((length-t)/release)
        for j, note in enumerate(notes):
            f = 440 * 2**((note-69)/12)
            for seat in (-1, 0, 1):
                # Independent bow speed, vibrato onset and tuning for each desk.
                a, b, c = rng.uniform(0, TAU, 3)
                vibrato = np.sin(TAU*rng.uniform(4.6, 5.6)*t+a)*ramp(t/.45)
                drift = .0016*np.sin(4*t+b) + .003*vibrato + .0024*seat
                phase = TAU*f/RATE*np.cumsum(1+drift) + c
                voice = np.zeros_like(t)
                for h in range(1, 15):
                    hz = h*f
                    body = .64 + .24*np.exp(-((hz-460)/180)**2) + .32*ramp((hz-620)/1250)
                    voice += np.sin(h*phase)*body/h**1.12/(1+(hz/3200)**3)
                voice += .04*noise(t, 750, 4200)
                swell = .88 + .12*np.sin(3.2*t+c)
                pan = .38*seat + .35*(.5-j/max(1,len(notes)-1))
                place(at+rng.uniform(0,.045), level*env*voice*swell, pan)

    def boom(at, level):
        t = clock(2.8)
        phase = TAU*(43*t + 4.8*(1-np.exp(-t/.064)))
        y = np.sin(phase) + .32*np.sin(2*phase)
        place(at, level*y*ramp(t/.009)*np.exp(-t/.42)*ramp((2.8-t)/.3))
        air(at, 1.9, level*.36, 42, 180, .025)
        air(at, .73, level*.14, 220, 2500, .009)

    # Rain on the skyline, then the enclosed electrical cabinet.
    for side in (-.87, .87):
        air(0, 6, .019, 530, 6600, .55, side)
        air(0, 5, .021, 100, 620, 2.7, side)
        for at in rng.uniform(.1, 4.48, 65):
            air(at, .042, rng.uniform(.005,.024), 1400, 5600, .002, side)
    strings(0, 5.8, [38, 45, 52], .042, 1.65, 1.45)
    for at in (.75, 1.18, 2.31):
        air(at, 3.4, .06, 34, 93, .42, -.19)
    air(4.32, .6, .055, 90, 980, .18)
    strings(4.48, 4.65, [38, 48, 53], .036)
    for at, gain in [(5.12,.055), (6.36,.08), (7.42,.12), (7.75,.32), (7.807,.14)]:
        strike(at, 173, gain, .09, .13)
        strike(at+.009, 917, gain*.43, .17, -.22)
        air(at, .086, gain*.5, 640, 5400, .002)
    boom(7.75, .24)
    air(8.03, .86, .043, 900, 5200, .47, -.4)
    strike(8.5, 587.33, .105, .68, -.35, True)

    # Accelerating bridge spans and travelling ion wake.
    strings(8.62, 4, [38, 45, 52, 57], .052)
    strings(11.65, 3.1, [33, 45, 52, 58, 64], .064, 1.22, .18)
    for i, at in enumerate([9, 9.84, 10.61, 11.3, 11.94, 12.5, 13, 13.45, 13.85, 14.21]):
        pan = -.72 + i*.16
        boom(at, .095+i*.010)
        air(at-.19, .6, .039+i*.003, 300, 3000, .19, pan)
        strike(at, [220,330,440,587,659][i//2], .067, .25, pan, True)
    air(11.8, 3.1, .09, 130, 1900, 2.75)

    # D add9, G maj9, A sus4, D. The lights answer the piano.
    air(15, .83, .065, 80, 1200, .5)
    boom(15.5, .52)
    for at, length, chord in [
        (15.26, 2.63, [38,45,54,64,69]),
        (17.22, 2.43, [43,50,59,66,71]),
        (19.07, 1.64, [45,52,57,62,69]),
        (20.19, 3.65, [38,45,54,62,66,76]),
    ]:
        strings(at, length, chord, .085, .53, min(1.6, length*.29))
    for at, note, gain in [(15.53,62,.27),(16.23,69,.22),(16.96,76,.18),
                           (17.62,74,.24),(18.38,71,.17),(19.36,69,.21),
                           (20.39,66,.22),(21.12,64,.15),(21.88,62,.19)]:
        strike(at, 440*2**((note-69)/12), gain, .94, -.21, True)
    for i in range(8):
        air(15.59+i*.53, .87, .028, 610, 4900, .12, (-1)**i*.72)

    # Early wall reflections and diffuse, high-frequency damped hall tail.
    t = clock(24)
    cut = 1 - .994*ramp((t-14.54)/.07)*ramp((15.46-t)/.46)
    mix *= cut[:,None]
    size = 1 << 21
    center = mix.mean(axis=1)
    source = np.fft.rfft(center, size)
    tail = clock(2.5)
    for channel in range(2):
        ir = noise(tail, 85, 4300)*np.exp(-tail/.39)*ramp((tail-.032)/.062)
        ir *= .26/np.linalg.norm(ir)
        for delay in (.019,.037,.061):
            ir[round(RATE*(delay+.004*channel))] += .13
        mix[:,channel] += cut*np.fft.irfft(source*np.fft.rfft(ir,size),size)[:N]

    mix *= (ramp(t/.08)*ramp((24-t)/2.12))[:,None]
    mix = np.tanh(mix*.68)
    return np.rint(mix * (23100/np.max(np.abs(mix)))).astype('<i2')


if __name__ == "__main__":
    pcm = render()
    with wave.open(sys.argv[1], "wb") as out:
        out.setparams((2, 2, RATE, N, 'NONE', 'not compressed'))
        out.writeframes(pcm.tobytes())
