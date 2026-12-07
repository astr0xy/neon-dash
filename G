const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d');
const lobby = document.getElementById('lobby');
const hud = document.getElementById('hud');
const result = document.getElementById('result');

const levels = [
  { name:'Neon Start', speed:5.2, jump:-12, color:'#40d9ff', seed:1 },
  { name:'Pulse City', speed:5.8, jump:-12.3, color:'#7657ff', seed:2 },
  { name:'Laser Run', speed:6.4, jump:-12.6, color:'#ff4d8d', seed:3 },
  { name:'Volt Tower', speed:7.0, jump:-12.8, color:'#ffb52e', seed:4 },
  { name:'Void Wave', speed:7.6, jump:-13.1, color:'#a84fff', seed:5 },
  { name:'Final Spark', speed:8.3, jump:-13.5, color:'#ff3b55', seed:6 }
];

let playerColor = localStorage.getItem('neonColor') || '#63ff43';
let saved = JSON.parse(localStorage.getItem('neonProgress') || '{}');
let active = 0, playing = false, dead = false, frame = 0, progress = 0;
let ground = 0, distance = 0, obstacles = [], particles = [];
let cube = { x:160, y:0, vy:0, size:38, rotation:0 };

function resize() {
  canvas.width = innerWidth * devicePixelRatio;
  canvas.height = innerHeight * devicePixelRatio;
  ctx.setTransform(devicePixelRatio,0,0,devicePixelRatio,0,0);
  ground = innerHeight - Math.max(100, innerHeight * .18);
}
addEventListener('resize', resize); resize();

document.documentElement.style.setProperty('--neon', playerColor);

function buildLobby() {
  const grid = document.getElementById('levelGrid');
  grid.innerHTML = '';
  levels.forEach((level,i) => {
    const card = document.createElement('button');
    card.className = 'level-card';
    card.style.setProperty('--card', `linear-gradient(135deg, ${level.color}55, #171a33 75%)`);
    const best = saved[i] || 0;
    card.innerHTML = `<span class="number">${i+1}</span><span class="best">${best}%</span><span class="name">${level.name}</span>`;
    card.onclick = () => startLevel(i);
    grid.appendChild(card);
  });
  document.getElementById('completedCount').textContent = `${Object.values(saved).filter(v=>v>=100).length}/${levels.length}`;

  const colors = ['#63ff43','#39e58c','#37d8ff','#3b82ff','#7657ff','#c54cff','#ff4f9a','#ff5959','#ff8a3d','#ffd43b','#fff76a','#ffffff'];
  const cg = document.getElementById('colorGrid');
  cg.innerHTML = '';
  colors.forEach(color => {
    const b = document.createElement('button');
    b.className = 'color' + (color === playerColor ? ' selected':'');
    b.style.setProperty('--c', color);
    b.onclick = () => { playerColor=color; localStorage.setItem('neonColor',color); document.documentElement.style.setProperty('--neon',color); buildLobby(); };
    cg.appendChild(b);
  });
}
buildLobby();

function startLevel(index) {
  active = index; lobby.classList.add('hidden'); result.classList.add('hidden'); canvas.style.display='block'; hud.style.display='flex';
  ground = innerHeight - Math.max(100, innerHeight*.18);
  cube = {x:Math.min(160, innerWidth*.2), y:ground-38, vy:0, size:38, rotation:0};
  obstacles=[]; particles=[]; distance=0; frame=0; progress=0; dead=false; playing=true;
  const level=levels[index];
  for(let x=700; x<7000; x+=180 + ((x*level.seed)%260)) {
    const type=(x/100+level.seed)%5;
    obstacles.push({x,y:ground-(type>3?70:38),w:type>3?60:38,h:type>3?70:38,type:type>3?'spike':'block'});
  }
  loop();
}

function jump() {
  if(!playing) return;
  if(cube.y >= ground-cube.size-2) cube.vy=levels[active].jump;
}
addEventListener('pointerdown', e => { if(playing && e.target===canvas) jump(); });
addEventListener('keydown', e => { if([' ','ArrowUp','KeyW'].includes(e.code)) { e.prevent; jump(); } });

document.getElementById('backBtn').onclick=showLobby;
document.getElementById('lobbyBtn').onclick=showLobby;
document.getElementById('retryBtn').onclick=()=>startLevel(active);
document.getElementById('nextBtn').onclick=()=>startLevel(Math.min(active+1,levels.length-1));

function showLobby() { playing=false; canvas.style.display='none'; hud.style.display='none'; result.classList.add('hidden'); lobby.classList.remove('hidden'); buildLobby(); }

function update() {
  if(!playing || dead) return;
  frame++;
  const level=levels[active];
  distance += level.speed;
  progress = Math.min(100, distance/70);
  document.getElementById('progressBar').style.width=progress+'%';
  document.getElementById('progressText').textContent=Math.floor(progress)+'%';

  cube.vy += .72; cube.y += cube.vy;
  if(cube.y >= ground-cube.size) { cube.y=ground-cube.size; cube.vy=0; cube.rotation=Math.round(cube.rotation/90)*90; }
  else cube.rotation += 5;

  obstacles.forEach(o => o.x -= level.speed);
  obstacles=obstacles.filter(o=>o.x>-100);
  if(progress>=100) finish(true);

  for(const o of obstacles) {
    const pad=7;
    if(cube.x+cube.size-pad>o.x && cube.x+pad<o.x+o.w && cube.y+cube.size-pad>o.y && cube.y+pad<o.y+o.h) finish(false);
  }
  if(frame%3===0) particles.push({x:cube.x,y:cube.y+cube.size/2,vx:-2-Math.random()*2,life:20,size:4+Math.random()*5});
  particles.forEach(p=>{p.x+=p.vx;p.life--;}); particles=particles.filter(p=>p.life>0);
}

function finish(win) {
  if(!playing || dead) return;
  dead=true; playing=false;
  if(win) saved[active]=Math.max(saved[active]||0,100); else saved[active]=Math.max(saved[active]||0,Math.floor(progress));
  localStorage.setItem('neonProgress',JSON.stringify(saved));
  document.getElementById('resultLabel').textContent=win?'LEVEL GESCHAFFT':'NOCH EIN MAL';
  document.getElementById('resultTitle').textContent=levels[active].name;
  document.getElementById('resultPercent').textContent=(win?100:Math.floor(progress))+'%';
  document.getElementById('nextBtn').style.display=win && active<levels.length-1?'inline-block':'none';
  setTimeout(()=>result.classList.remove('hidden'),250);
}

function drawGrid() {
  ctx.fillStyle='#0b1021'; ctx.fillRect(0,0,innerWidth,innerHeight);
  ctx.strokeStyle=levels[active].color+'24'; ctx.lineWidth=2;
  const offset=-((distance*2)%80);
  for(let x=offset;x<innerWidth;x+=80){ctx.beginPath();ctx.moveTo(x,0);ctx.lineTo(x,innerHeight);ctx.stroke();}
  for(let y=ground%80;y<ground;y+=80){ctx.beginPath();ctx.moveTo(0,y);ctx.lineTo(innerWidth,y);ctx.stroke();}
  ctx.fillStyle='#151b31'; ctx.fillRect(0,ground,innerWidth,innerHeight-ground);
  ctx.fillStyle=levels[active].color; ctx.fillRect(0,ground,innerWidth,5); ctx.shadowBlur=18; ctx.shadowColor=levels[active].color; ctx.fillRect(0,ground,innerWidth,2); ctx.shadowBlur=0;
}

function draw() {
  drawGrid();
  for(const p of particles){ctx.globalAlpha=p.life/20;ctx.fillStyle=playerColor;ctx.fillRect(p.x,p.y,p.size,p.size);} ctx.globalAlpha=1;
  obstacles.forEach(o=>{
    ctx.fillStyle=levels[active].color+'22'; ctx.strokeStyle=levels[active].color; ctx.lineWidth=4; ctx.shadowBlur=16; ctx.shadowColor=levels[active].color;
    if(o.type==='spike'){ctx.beginPath();ctx.moveTo(o.x,o.y+o.h);ctx.lineTo(o.x+o.w/2,o.y);ctx.lineTo(o.x+o.w,o.y+o.h);ctx.closePath();ctx.fill();ctx.stroke();}
    else {ctx.fillRect(o.x,o.y,o.w,o.h);ctx.strokeRect(o.x,o.y,o.w,o.h);}
  }); ctx.shadowBlur=0;
  ctx.save(); ctx.translate(cube.x+cube.size/2,cube.y+cube.size/2); ctx.rotate(cube.rotation*Math.PI/180); ctx.fillStyle=playerColor; ctx.shadowBlur=24; ctx.shadowColor=playerColor; ctx.fillRect(-cube.size/2,-cube.size/2,cube.size,cube.size); ctx.strokeStyle='#fff';ctx.lineWidth=3;ctx.strokeRect(-cube.size/2,-cube.size/2,cube.size,cube.size);ctx.restore();
}

function loop(){if(!canvas.style.display || canvas.style.display==='none')return; update();draw(); if(playing||dead) requestAnimationFrame(loop);}
