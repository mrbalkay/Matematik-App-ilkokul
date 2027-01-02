"""Cümleleri seçilen sesle üretir. Hazırlayan: Mehmet BALKAY
pip install torch==2.9.1 torchaudio==2.9.1 voxcpm==2.0.3 soundfile
python uret.py ana/1-elif-ogretmen.flac cumleler.txt HEDEF [tohum]"""
import pathlib
import sys

import soundfile as sf
import torch
from voxcpm import VoxCPM

# Ana kayıtların üçünde de okunan metin; ses kimliğini kilitlemek için birebir aynı kalmalı
METIN = 'Merhaba! Hadi birlikte oynayalım. Yedi artı beş kaç eder? Doğru balona dokun. Harika, çok güzel bildin!'
ana, liste, hedef = sys.argv[1:4]
tohum = int(sys.argv[4]) if len(sys.argv) > 4 else 7
pathlib.Path(hedef).mkdir(parents=True, exist_ok=True)
m = VoxCPM.from_pretrained('openbmb/VoxCPM2', load_denoiser=False, optimize=False)
for i, cumle in enumerate(s for s in pathlib.Path(liste).read_text(encoding='utf-8').splitlines() if s.strip()):
    torch.manual_seed(tohum)
    w = m.generate(text=cumle, prompt_wav_path=ana, prompt_text=METIN, reference_wav_path=ana, cfg_value=2.0, inference_timesteps=10)
    sf.write(f'{hedef}/{i:04d}.wav', w, m.tts_model.sample_rate)
