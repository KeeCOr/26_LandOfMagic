"""Original LivingMansion synthesis. No recordings, downloads or external samples."""
import math, wave, struct, hashlib, json, random, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'assets/audio/feedback'
OUT.mkdir(parents=True, exist_ok=True)
RATE = 22050
SPECS = {
 'hit': (.15, (190, 95), .35), 'death': (.32, (130, 55), .3),
 'launch': (.13, (900, 400), .5), 'slash': (.18, (560, 190), .65),
 'castle_hit': (.3, (82, 44), .35), 'heal': (.48, (523.25,659.25,783.99), 0),
 'deploy': (.35, (392,523.25,659.25), .03), 'wave': (.5, (196,293.66), .08),
 'victory': (.85, (523.25,659.25,783.99,1046.5), 0),
 'defeat': (.8, (392,329.63,261.63,196), .03),
}
manifest=[]
for index,(name,(duration,notes,noise)) in enumerate(SPECS.items()):
 if '--pilot' in sys.argv and name != 'hit': continue
 rng=random.Random(261118+index); samples=[]; phase=0
 for i in range(round(duration*RATE)):
  t=i/RATE; p=i/(round(duration*RATE)-1)
  envelope=min(1,t/.005)*min(1,(duration-t)/.025)*(1-p)**1.3
  if name in ['heal','deploy','victory','defeat','wave']:
   note=min(len(notes)-1,int(p*len(notes))); f=notes[note]
   phase+=2*math.pi*f/RATE
   value=(math.sin(phase)+.22*math.sin(phase*2)+.08*math.sin(phase*3))*.65
  else:
   phase+=2*math.pi*(notes[0]+(notes[1]-notes[0])*p)/RATE
   value=math.sin(phase)*(1-noise)+rng.uniform(-1,1)*noise
  samples.append(value*envelope*.65)
 samples[0]=samples[-1]=0
 pcm=b''.join(struct.pack('<h',round(max(-.85,min(.85,s))*32767)) for s in samples)
 file=OUT/(name+'.wav')
 with wave.open(str(file),'wb') as f:
  f.setparams((1,2,RATE,len(samples),'NONE','not compressed'));f.writeframes(pcm)
 peak=max(abs(s) for s in samples);rms=math.sqrt(sum(s*s for s in samples)/len(samples))
 assert .01<peak<.86 and rms>.005
 manifest.append({'file':file.relative_to(ROOT).as_posix(),'seconds':len(samples)/RATE,'peak':peak,'rms':rms,'sha256':hashlib.sha256(file.read_bytes()).hexdigest()})
(OUT/'manifest.json').write_text(json.dumps({'created':'2026-11-18','creator':'Original task-authored deterministic synthesis','rights':'No third-party samples or copied melodies. Generated for this project.','generator':'scripts/generate_feedback_audio.py','sample_rate':RATE,'channels':1,'bits':16,'assets':manifest},ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps(manifest))
