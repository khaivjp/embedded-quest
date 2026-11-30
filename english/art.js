// Original instrument drawings. All labels describe the pictured signal or component.
function illustration(id) {
  const wire=(d,c="#78e8cc",w=5)=>`<path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/>`;
  const rect=(x,y,w,h,fill,r=5,stroke="none")=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" stroke="${stroke}" stroke-width="2"/>`;
  const circ=(x,y,r,fill)=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}"/>`;
  const txt=(x,y,s,n=15)=>`<text x="${x}" y="${y}" fill="#ccded8" font-size="${n}" text-anchor="middle" font-family="monospace">${s}</text>`;
  const gold="#ffc16a", mint="#78e8cc", lead="#b5c8c7", dark="#172f35",red="#f0796d";
  const set=(n,fn)=>Array.from({length:n},(_,i)=>fn(i)).join("");
  const pack=(name)=>set(8,i=>wire(`M${93+i*16} 48v19m0 68v19`,lead,6))+rect(73,63,154,76,"#2d464e",10,"#83aaa9")+circ(86,76,4,gold)+txt(150,107,name,19);
  const pins=wire("M32 100H268",lead,7);
  const axis=wire("M38 47v89h226","#657f87",2);
  const drawings = {
    resistor:()=>pins+rect(86,76,128,48,"#d5af74",21)+set(4,i=>rect([104,123,144,184][i],77,9,46,["#774938","#27272a","#af473b","#f9cf59"][i],2)),
    capacitor:()=>wire("M128 139v37m39-37v26",lead,6)+rect(106,43,92,102,"#348d8a",8)+rect(166,46,17,93,"#b8dacc",2)+txt(174,96,"−",21)+'<ellipse cx="152" cy="46" rx="45" ry="12" fill="#baccc9"/>'+wire("M135 44l28 4m-18-9 13 14","#71898c",2),
    diode:()=>pins+rect(89,78,122,44,"#485056",12,"#99a5a2")+rect(180,79,14,42,lead,2)+txt(75,142,"A")+txt(219,142,"K"),
    led:()=>wire("M135 112v56m32-56v43",lead,6)+`<path d="M114 110V82a36 36 0 0 1 72 0v28Z" fill="${red}"/>`+rect(107,106,86,10,"#e65c52")+wire("M128 77q1-14 13-17","#ffc1a5",4)+wire("M196 67l22-17m-10 0 11-2-4 11M196 86l32-19m-10 0 11-3-4 10",gold,3),
    switch:()=>wire("M44 109h60m89 0h63",lead)+circ(109,109,8,mint)+circ(184,109,8,mint)+wire("M110 94h75M149 92V67",gold,5)+rect(125,59,49,9,gold)+txt(150,145,"N.O."),
    ground:()=>wire("M150 48v60m-48 0h96m-80 16h64m-49 16h34",mint,6)+circ(150,43,7,gold)+txt(219,76,"0 V"),
    mcu:()=>pack("")+rect(88,80,49,40,dark)+txt(112,104,"CPU",13)+txt(181,94,"MEM",13)+txt(181,120,"I/O",13)+wire("M141 99h12",mint,2),
    gpio:()=>rect(38,65,112,71,"#39695a",4)+set(4,i=>rect(126,72+15*i,17,9,i===2?gold:lead,2))+wire("M145 106h38l17-18h49m-10-9 12 9-12 9",gold,4)+txt(88,108,"PORT",17)+txt(220,135,"IN / OUT",13),
    uart:()=>rect(35,66,62,73,dark,6,mint)+rect(205,66,62,73,dark,6,mint)+txt(64,93,"TX")+txt(64,122,"RX")+txt(236,93,"TX")+txt(236,122,"RX")+wire("M97 86l108 32m-12-11 12 11-17 1",gold,3)+wire("M205 86L97 118m9-10-9 10 15 1",mint,3),
    adc:()=>wire("M21 103q15-44 30 0t30 0",gold,3)+rect(99,75,67,51,dark,6,mint)+txt(132,106,"A → D",14)+wire("M172 102h20m-6-5 7 5-7 5",mint,3)+txt(233,109,"1011",20),
    pwm:()=>axis+wire("M40 123h20V63h42v60h26V63h42v60h26V63h42v60h23",mint,4)+txt(81,49,"HIGH",12)+txt(205,158,"time →",13),
    watchdog:()=>circ(128,96,51,"#32494a")+circ(128,96,42,dark)+wire("M128 65v32l22 9",gold,6)+wire("M194 73q40 25 4 56m3-14-5 16 17-4",mint,4)+txt(224,149,"RESET",14),
    cpu:()=>pack("")+txt(150,96,"ALU",21)+txt(150,120,"CONTROL",12),
    ram:()=>rect(39,69,222,66,"#337869",7)+set(4,i=>rect(53+i*52,80,40,31,dark,3))+set(20,i=>rect(49+i*10,125,6,14,gold,1))+rect(151,126,7,13,"#162e33",0),
    flash:()=>pack("NVM")+txt(150,124,"ERASE  /  WRITE",10),
    bus:()=>rect(29,69,53,64,dark,4,mint)+rect(217,69,53,64,dark,4,mint)+set(8,i=>wire(`M82 ${76+i*7}H217`,i%2?gold:mint,2))+txt(149,157,"D0 … D7",15),
    register:()=>set(8,i=>rect(29+i*30,77,29,43,i%2?dark:"#37524f",2,mint)+txt(43+i*30,105,"10100110"[i],17))+txt(148,150,"R0"),
    sink:()=>rect(59,124,180,12,lead,2)+set(9,i=>rect(60+i*20,62,13,62,"#7fa2a6",1)+rect(60+i*20,62,4,62,"#c1d6d4",1))+rect(88,139,124,10,dark,2)+wire("M95 54q-10-9 0-20m50 20q-10-9 0-20m50 20q-10-9 0-20",gold,3)
  };
  return `<svg viewBox="0 0 300 190" role="img" aria-label="Hình minh họa: ${cards.find(c=>c.id===id).vi}" xmlns="http://www.w3.org/2000/svg">${drawings[id]()}</svg>`;
}
