const LT=[['Neon','Neon-vuurtoren'],['Volcano','Vulkaan'],['Moon','Maanbasis'],['Polar','Pool'],['Dome','Onderwaterkoepel'],['Desert','Woestijn'],['Ghost','Spookvuurtoren'],['Jungle','Jungletempel'],['Cloud','Wolkeneiland'],['Abyss','De Afgrond']];
const ST=['Krabbeneiland','Meeuwenrots','Mangrovemoeras','Scheepswrakbaai','Spookschipkust','Mijneneiland','IJsschots','Pirateneiland','Kwallenlagune','Vervallen havenstad','Paddenstoelenwoud','Stormklif','Lavakust','Mistarchipel','De Laatste Haven'];
const df=(on,l=1)=>`<div class=df><div class="btn ${on==0?'y':''}">Normaal</div><div class="btn ${on==1?'y':l<1?'off':''}">Hard</div><div class="btn ${on==2?'y':'off'}">Nightmare</div></div>`;
const lv=n=>`<div class=lv>${[1,2,3,4,5,6,7].map(i=>`<div class="${i==n?'n':i>n?'x':''}">${i}</div>`).join('')}</div>`;
const pt=`<div class=pt><div>J</div><div>M</div><div class=e>+</div><div class=e>+</div></div>`;
const CH=[['Gewoon','#9b9b9b','41%'],['Ongewoon','#4fa83c','31%'],['Zeldzaam','#3f80da','18%'],['Episch','#9a4ed6','8%'],['Legendarisch','#dd9113','2%']];
const ch=CH.map(([n,c,v])=>`<div class=rw><div class=ge style="background:${c}"></div>${n}<b>${v}</b></div>`).join('');
const Q=s=>document.getElementById(s);
