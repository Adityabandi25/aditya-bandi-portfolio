function theme(dark){
 document.documentElement.dataset.theme=dark?'dark':'light'
 for(const b of document.querySelectorAll('.mode')){
 b.textContent=dark?'☀':'☾'
 b.title=dark?'Use light theme':'Use dark theme'
 b.setAttribute('aria-label',b.title)
 b.onclick=()=>{try{localStorage.setItem('ab-mode',dark?'light':'dark')}catch{}theme(!dark)}
 }
}
let preference;try{preference=localStorage.getItem('ab-mode')}catch{}
theme(preference?preference==='dark':matchMedia('(prefers-color-scheme:dark)').matches)
