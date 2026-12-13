// Each level is drawn as one oblong dinner plate, with rice, curry and garnish.
const dish=`<svg viewBox="0 0 56 41" xmlns="http://www.w3.org/2000/svg">
<ellipse cx="28" cy="24" rx="26" ry="15" fill="#101622"/>
<ellipse cx="28" cy="22" rx="25.5" ry="15" fill="#99a8b3"/>
<ellipse cx="28" cy="19.5" rx="25.5" ry="14.5" fill="#f5f5e7" stroke="#121721" stroke-width="1.6"/>
<ellipse cx="28" cy="19" rx="21" ry="11.5" fill="#df8620" stroke="#ad6921" stroke-width="1.5"/>
<path d="M8 19 Q7 13 11 11 Q12 6 17 7 Q19 3 23 6 Q28 3 29 9 Q34 10 31 14 Q35 17 29 20 Q28 25 23 23 Q20 27 16 25 Q8 25 8 19Z" fill="#ffffed" stroke="#d7c49c"/>
<path d="M14 15l2 -2m6 -2l2 1m-6 7l1 -2m6 3l2 -2" stroke="#c5b28f" stroke-width="1.7" stroke-linecap="round"/>
<path d="M34 17l4-4 5 3 -2 6 -7 -1zM23 27l5-4 4 3 -2 3z" fill="#943914"/>
<path d="M33 15l5-3 4 3 -3 3 -5 -1zM23 26l5-4 3 2 -1 3z" fill="#ffc43e"/>
<circle cx="38" cy="24" r="2" fill="#578523"/><circle cx="44" cy="20" r="2.2" fill="#b83317"/><circle cx="31" cy="20" r="1.8" fill="#649436"/>
</svg>`
export function plates(el,n){
 if(el.dataset.n==n)return
 el.dataset.n=n;el.setAttribute('aria-label','通緝 '+n+' / 3 碟咖哩飯')
 el.innerHTML=[0,1,2].map(i=>'<i style="display:inline-block;width:1.87em;height:1.42em;filter:'+(i<n?'drop-shadow(0 1px 3px #fa9b3255)':'grayscale(1) brightness(.56)')+'">'+dish+'</i>').join('')
}
