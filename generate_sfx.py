import wave
import struct
import math
import random
import os

SAMPLE_RATE = 44100

def write_wav(filename, samples, sample_rate=SAMPLE_RATE):
    os.makedirs(os.path.dirname(filename), exist_ok=True)
    with wave.open(filename, 'wb') as wav_file:
        n_channels = 1
        sampwidth = 2
        n_frames = len(samples)
        comptype = "NONE"
        compname = "not compressed"
        wav_file.setparams((n_channels, sampwidth, sample_rate, n_frames, comptype, compname))
        
        # Clamp and pack as 16-bit PCM
        packed = []
        for s in samples:
            val = max(-1.0, min(1.0, s))
            int_val = int(val * 32767.0)
            packed.append(struct.pack('<h', int_val))
        wav_file.writeframes(b''.join(packed))
    print(f"Generated {filename} ({len(samples)/sample_rate:.3f}s)")

# 1. PLAYER LASER - POWER I
# Thin, sharp, high-frequency synthetic zap, fast transient
def gen_laser_power_1():
    duration = 0.085
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 48.0) * (1.0 - math.exp(-t * 800.0))
        # Pitch sweep from 1850Hz -> 380Hz
        freq = 380.0 + (1850.0 - 380.0) * math.exp(-t * 55.0)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        # Mixed sine + subtle square harmonic
        wave_val = 0.75 * math.sin(phase) + 0.25 * (1.0 if math.sin(phase) > 0 else -1.0)
        samples.append(wave_val * env * 0.7)
    return samples

# 2. PLAYER LASER - POWER II
# Thicker, stronger transient, more mid-frequency body, aggressive bite
def gen_laser_power_2():
    duration = 0.11
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase1 = 0.0
    phase2 = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 36.0) * (1.0 - math.exp(-t * 900.0))
        # Sweeps: 1350Hz -> 220Hz and 880Hz -> 180Hz (dual oscillator)
        freq1 = 220.0 + 1130.0 * math.exp(-t * 42.0)
        freq2 = 180.0 + 700.0 * math.exp(-t * 40.0)
        phase1 += 2.0 * math.pi * freq1 / SAMPLE_RATE
        phase2 += 2.0 * math.pi * freq2 / SAMPLE_RATE
        
        # Saturated saw + sine combo for rich laser body
        saw = 2.0 * (phase1 / (2.0 * math.pi) - math.floor(phase1 / (2.0 * math.pi) + 0.5))
        sine = math.sin(phase2)
        wave_val = 0.55 * saw + 0.45 * sine
        # Add a tiny punch click at t=0
        click = (random.random() * 2.0 - 1.0) * math.exp(-t * 300.0) * 0.3
        samples.append((wave_val + click) * env * 0.75)
    return samples

# 3. PLAYER LASER - POWER III
# Substantially heavier, low/mid punch, strong electrical crack, wide synth beam
def gen_laser_power_3():
    duration = 0.135
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase1 = 0.0
    phase2 = 0.0
    phase_sub = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 28.0) * (1.0 - math.exp(-t * 1200.0))
        freq1 = 140.0 + 980.0 * math.exp(-t * 35.0)
        freq2 = 180.0 + 1450.0 * math.exp(-t * 48.0)
        freq_sub = 75.0 + 180.0 * math.exp(-t * 25.0)
        
        phase1 += 2.0 * math.pi * freq1 / SAMPLE_RATE
        phase2 += 2.0 * math.pi * freq2 / SAMPLE_RATE
        phase_sub += 2.0 * math.pi * freq_sub / SAMPLE_RATE
        
        # Heavy distortion / wavefold
        w1 = math.sin(phase1)
        w2 = (1.0 if math.sin(phase2) > 0.0 else -1.0) * 0.4
        w_sub = math.sin(phase_sub) * 0.55
        raw = w1 + w2 + w_sub
        # Saturate
        dist = math.tanh(raw * 1.6)
        # Intense electrical transient burst at start
        crack = (random.random() * 2.0 - 1.0) * math.exp(-t * 250.0) * 0.45
        samples.append((dist + crack) * env * 0.8)
    return samples

# 4. CONFIRMED HIT SFX (AUDIO I.1 — ARCADE IMPACT REVISION)
# Violent synthetic transient, instantaneous hard attack, sharp pitch sweep, ring-mod bite (0.078s)
# Character: KRAK / BZRT early arcade impact
def gen_hit_confirmed():
    duration = 0.078
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase_car = 0.0
    phase_mod = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        # Envelope: Instantaneous hard attack, steep exponential decay (clean cutoff by ~75ms)
        env = math.exp(-t * 48.0) * (1.0 - math.exp(-t * 2000.0))
        
        # Aggressive pitch sweep: 3400Hz -> 260Hz
        freq_car = 260.0 + 3140.0 * math.exp(-t * 90.0)
        # Ring mod / FM frequency
        freq_mod = 850.0 + 1200.0 * math.exp(-t * 60.0)
        
        phase_car += 2.0 * math.pi * freq_car / SAMPLE_RATE
        phase_mod += 2.0 * math.pi * freq_mod / SAMPLE_RATE
        
        # Square / Saw wave harmonic synthesis
        saw = 2.0 * (phase_car / (2.0 * math.pi) - math.floor(phase_car / (2.0 * math.pi) + 0.5))
        sqr = 1.0 if math.sin(phase_car) > 0.0 else -1.0
        ring = math.sin(phase_mod)
        
        # Mixed aggressive synth core with ring modulation
        synth_core = (0.5 * saw + 0.5 * sqr) * (0.6 + 0.4 * ring)
        
        # Transient noise burst (first ~25ms)
        noise_env = math.exp(-t * 110.0)
        noise = (random.random() * 2.0 - 1.0) * noise_env * 0.9
        
        raw = synth_core * 1.4 + noise
        
        # Saturated soft-clipping for arcade punch
        dist = math.tanh(raw * 2.6)
        samples.append(dist * env * 0.85)
    return samples

# 5. ENEMY DESTRUCTION SFX (AUDIO I.1 — ARCADE IMPACT REVISION)
# Structural Impact KRAK -> Electronic Failure FM/Cascades -> Rapid Disintegration (0.30s)
# Multi-kill safe: compact low-punch, high-frequency fragmentation, clean cutoff
def gen_enemy_destruction():
    duration = 0.30
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase_krak = 0.0
    phase_osc1 = 0.0
    phase_osc2 = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        
        # Overall master envelope
        env = math.exp(-t * 12.0) * (1.0 - math.exp(-t * 1800.0))
        
        # 1. Structural Impact Transient (0 - 60ms) - shares DNA with hit_confirmed
        env_krak = math.exp(-t * 50.0)
        f_krak = 220.0 + 3200.0 * math.exp(-t * 85.0)
        phase_krak += 2.0 * math.pi * f_krak / SAMPLE_RATE
        krak_saw = 2.0 * (phase_krak / (2.0 * math.pi) - math.floor(phase_krak / (2.0 * math.pi) + 0.5))
        krak_noise = (random.random() * 2.0 - 1.0) * env_krak * 0.8
        krak = (krak_saw * 0.7 + krak_noise) * env_krak
        
        # 2. Electronic Failure / Descending cascades (30 - 200ms)
        f_osc1 = 110.0 + 1690.0 * math.exp(-t * 18.0)
        f_fm = 180.0 + 400.0 * math.sin(t * 140.0) # Sputter FM modulation
        f_osc2 = 75.0 + 875.0 * math.exp(-t * 22.0) + f_fm * math.exp(-t * 15.0)
        
        phase_osc1 += 2.0 * math.pi * f_osc1 / SAMPLE_RATE
        phase_osc2 += 2.0 * math.pi * f_osc2 / SAMPLE_RATE
        
        osc1 = (1.0 if math.sin(phase_osc1) > 0.0 else -1.0) * 0.45
        osc2 = math.sin(phase_osc2) * 0.55
        
        # 3. Disintegrating Noise & digital sputter (80 - 300ms)
        noise_mod = (1.0 if math.sin(t * 380.0) > -0.2 else 0.0) # digital chop/sputter
        frag_noise = (random.random() * 2.0 - 1.0) * math.exp(-t * 16.0) * (0.4 + 0.6 * noise_mod)
        
        # Combine layers
        raw = krak * 1.5 + (osc1 + osc2) * 0.85 + frag_noise * 0.65
        
        # Saturated arcade distortion
        dist = math.tanh(raw * 1.8)
        samples.append(dist * env * 0.85)
    return samples

# 6. SHIELD IMPACT / COLLAPSE SFX (AUDIO I.1 — ARCADE IMPACT REVISION)
# Violent synthetic attack + dual-direction resonant dispersion + ionized electrical crackle (0.24s)
def gen_shield_impact():
    duration = 0.24
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase_lead = 0.0
    phase_sweep_dn = 0.0
    phase_sweep_up = 0.0
    phase_mod = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 15.0) * (1.0 - math.exp(-t * 2200.0))
        
        # Violent synthetic attack transient (0 - 40ms)
        env_trans = math.exp(-t * 60.0)
        f_lead = 450.0 + 3800.0 * math.exp(-t * 110.0)
        phase_lead += 2.0 * math.pi * f_lead / SAMPLE_RATE
        transient_sqr = (1.0 if math.sin(phase_lead) > 0.0 else -1.0) * env_trans * 0.9
        transient_noise = (random.random() * 2.0 - 1.0) * env_trans * 0.8
        
        # Dual resonant dispersion sweeps: Downward core field + Upward ionized sizzle
        f_dn = 280.0 + 1600.0 * math.exp(-t * 22.0)
        f_up = 800.0 + 1400.0 * (1.0 - math.exp(-t * 28.0))
        f_mod = 420.0 + 1200.0 * math.exp(-t * 35.0) # Ring modulation
        
        phase_sweep_dn += 2.0 * math.pi * f_dn / SAMPLE_RATE
        phase_sweep_up += 2.0 * math.pi * f_up / SAMPLE_RATE
        phase_mod += 2.0 * math.pi * f_mod / SAMPLE_RATE
        
        ring = math.sin(phase_mod)
        wave_dn = math.sin(phase_sweep_dn) * (0.6 + 0.4 * ring)
        wave_up = (2.0 * (phase_sweep_up / (2.0 * math.pi) - math.floor(phase_sweep_up / (2.0 * math.pi) + 0.5))) * 0.35
        
        # Ionized electrical crackle
        crackle = (random.random() * 2.0 - 1.0) * math.exp(-t * 25.0) * 0.4
        
        raw = transient_sqr + transient_noise + wave_dn * 0.9 + wave_up * 0.7 + crackle
        dist = math.tanh(raw * 2.0)
        samples.append(dist * env * 0.85)
    return samples

# 7. HULL IMPACT SFX
# Harder, drier, lower, mechanical structural clack / thud (0.16s)
def gen_hull_impact():
    duration = 0.16
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 26.0)
        # Low mechanical thud 140Hz -> 40Hz
        freq = 40.0 + 140.0 * math.exp(-t * 45.0)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        
        thud = math.sin(phase) * 0.8
        click = (random.random() * 2.0 - 1.0) * math.exp(-t * 160.0) * 0.8
        dist = math.tanh(thud + click)
        samples.append(dist * env * 0.85)
    return samples

# 8. SHIELD RECHARGE SFX
# Rising energy sweep + clean positive activation tone (0.28s)
def gen_shield_recharge():
    duration = 0.28
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        # Envelope rises then gently falls
        if t < 0.20:
            env = (t / 0.20) ** 1.5
        else:
            env = math.exp(-(t - 0.20) * 22.0)
        
        # Upward exponential chirp: 220Hz -> 1320Hz
        freq = 220.0 * math.exp(t * 6.4)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        
        tone = math.sin(phase) * 0.75 + math.sin(phase * 2.0) * 0.25
        samples.append(tone * env * 0.7)
    return samples

# 9. POWER TIER-UP SFX
# Luminous ascending arcade power chime / arpeggio sweep (0.22s)
def gen_power_tier_up():
    duration = 0.22
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    # 3-step rapid ascending micro-tones: 523Hz (C5) -> 659Hz (E5) -> 784Hz (G5) -> 1046Hz (C6)
    tones = [523.25, 659.25, 783.99, 1046.50]
    phase = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        step = min(3, int(t / 0.05))
        freq = tones[step]
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        
        step_t = t - step * 0.05
        step_env = math.exp(-step_t * 24.0)
        tone = math.sin(phase) + 0.3 * math.sin(phase * 2.0)
        samples.append(tone * step_env * 0.6)
    return samples

# 10. POWER TIER-DOWN SFX
# Subtle descending synthetic de-energize tone (0.16s)
def gen_power_tier_down():
    duration = 0.16
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        env = math.exp(-t * 20.0)
        # Descending: 580Hz -> 180Hz
        freq = 180.0 + 400.0 * math.exp(-t * 22.0)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        tone = math.sin(phase) * 0.65
        samples.append(tone * env * 0.45)
    return samples

# 11. BARREL ROLL SFX
# Synthetic energetic movement swoosh / air-tunnel whoosh (0.35s)
def gen_barrel_roll():
    duration = 0.35
    n_samples = int(SAMPLE_RATE * duration)
    samples = []
    phase = 0.0
    for i in range(n_samples):
        t = i / SAMPLE_RATE
        # Bell curve envelope peaked at t=0.15s
        env = math.exp(-((t - 0.14) ** 2) / 0.015)
        # Sweeping bandpass noise + low resonance
        f_res = 180.0 + 350.0 * math.sin(t * math.pi / duration)
        phase += 2.0 * math.pi * f_res / SAMPLE_RATE
        
        noise = (random.random() * 2.0 - 1.0) * 0.6
        whine = math.sin(phase) * 0.45
        samples.append((noise + whine) * env * 0.75)
    return samples

if __name__ == "__main__":
    out_dir = "assets/sound/fx"
    write_wav(f"{out_dir}/laser_power_1.wav", gen_laser_power_1())
    write_wav(f"{out_dir}/laser_power_2.wav", gen_laser_power_2())
    write_wav(f"{out_dir}/laser_power_3.wav", gen_laser_power_3())
    write_wav(f"{out_dir}/hit_confirmed.wav", gen_hit_confirmed())
    write_wav(f"{out_dir}/enemy_destruction.wav", gen_enemy_destruction())
    write_wav(f"{out_dir}/shield_impact.wav", gen_shield_impact())
    write_wav(f"{out_dir}/hull_impact.wav", gen_hull_impact())
    write_wav(f"{out_dir}/shield_recharge.wav", gen_shield_recharge())
    write_wav(f"{out_dir}/power_tier_up.wav", gen_power_tier_up())
    write_wav(f"{out_dir}/power_tier_down.wav", gen_power_tier_down())
    write_wav(f"{out_dir}/barrel_roll.wav", gen_barrel_roll())
    print("All core SFX generated successfully!")
