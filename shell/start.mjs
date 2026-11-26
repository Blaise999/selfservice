import {launchTarget,SPLASH_HOLD_MS,SPLASH_FADE_MS} from './routes.mjs';
const retry=document.querySelector('#retry'),status=document.querySelector('#status');
const reception=location.pathname==='/reception.html';
let navigating=false,recoveryTimer;
function open(){
  if(navigating)return;
  navigating=true;
  retry.hidden=true;
  status.textContent=reception?'Connecting reception terminal…':'Opening your workspace…';
  document.body.classList.remove('retrying');
  document.body.classList.add('departing');
  clearTimeout(recoveryTimer);
  const fade=window.matchMedia('(prefers-reduced-motion: reduce)').matches?0:SPLASH_FADE_MS;
  setTimeout(()=>{
    recoveryTimer=setTimeout(()=>{
      navigating=false;
      document.body.classList.remove('departing');
      document.body.classList.add('retrying');
      retry.hidden=false;
      status.textContent=reception?'If the terminal has not opened, try again.':'If your workspace has not opened, try again.';
    },8000);
    window.location.replace(launchTarget(location.pathname));
  },fade);
}
retry.addEventListener('click',open);
// Start the hold after the initial splash has been presented to the webview.
requestAnimationFrame(()=>requestAnimationFrame(()=>setTimeout(open,SPLASH_HOLD_MS)));
